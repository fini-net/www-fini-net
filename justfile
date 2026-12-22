import? '.just/gh-process.just'
import? '.just/template-sync.just'
import? '.just/repo-toml.just'
import? '.just/pr-hook.just'
import? '.just/cue-verify.just'
import? '.just/copilot.just'
import? '.just/claude.just'
import? '.just/shellcheck.just'
import? '.just/hugo.just'
import? '.just/compliance.just'
import? '.just/hooks.just'

# "list" is already used in the parent (default with no args)
[group('Local')]
local_list:
    just --list

# run Lighthouse locally against the committed public/ (needs: npm install -g @lhci/cli)
[group('Local')]
lighthouse:
    #!/usr/bin/env bash
    set -euo pipefail
    if ! command -v lhci >/dev/null 2>&1; then
        echo "{{RED}}lighthouse needs 'lhci' but cannot find it in PATH (try: npm install -g @lhci/cli){{NORMAL}}"
        exit 1
    fi
    lhci collect --static-dist-dir=./public --numberOfRuns=3
    lhci assert --config=./lighthouserc.json

# convert header from twiki to hugo and turn HTML anchors into Markdown
[no-cd]
[group('Hugo_Convert')]
fix_twiki_headers:
    #!/usr/bin/env perl

    use strict;
    use warnings;

    our $^I = '.bak';

    while ( my $file = glob '*.txt' ) {
      print "Processing $file\n";

      our @ARGV = ($file);

      while ( <ARGV> ) {
         #tr/a-z/A-Z/;
         # %META:TOPICINFO{author="ChristopherHicks" date="1177432982" format="1.1" version="1.13"}%

         s/^%META:TOPICINFO[{]
           author="(.+?)"
           \s+
           date="(\d+)"
           [ ]
           format="1.1"
           [ ]
           version="([\d.]+)"
           [}]%
          /generate($file,$1,$2,$3)
          /exm;
         #s/<a.*?href="(.*?)".*?>(.*?)<\/a>/[$2]($1)/g; # fix html anchors
         print;
      }
    }

    sub generate {
        my ($file_name, $author, $unixdate, $version) = @_;

        my $iso_date = `TZ=UTC date -r $unixdate -Iseconds`;
        $iso_date =~ s/\s+$//; # strip trailing whitespace

        $file_name =~ s/[.]txt$//; # strip extension

        return <<"END_TEXT";
    <pre>
    +++
    title = '$file_name'
    date = $iso_date
    draft = false
    description = 'Converted from twiki - v$version'
    cover.hidden = true
    #tags = []
    +++
    </pre>
    END_TEXT
        #return "FUNCTION ($author, $date, $version)";
    }

# semi-complete conversion of twiki docs into hugo Markdown
[group('Hugo_Convert')]
twiki2hugo:
    #!/usr/bin/env bash
    cd content || echo "cd failed" && exit 3

    just fix_twiki_headers
    rm ./*.bak

    for src_file in *.txt
    do
        [[ $src_file == "WebImages.txt" ]] && continue # skip brokenness
        dest_file="${src_file%.txt}.md"
        echo "$src_file into $dest_file"
        pandoc -f twiki -t commonmark "$src_file" > "$dest_file"
    done

# regenerate static/logo/fini_logo.svg from the editable source (text to paths)
[group('Logo')]
logo-svg:
    #!/usr/bin/env bash
    set -euo pipefail
    src="static/logo/fini_logo-editable.svg"
    dest="static/logo/fini_logo.svg"
    hint="try: brew install inkscape (macOS)"
    hint+=" or apt install inkscape libxml2-utils (Debian/Ubuntu)"
    for tool in inkscape xmllint; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            echo "{{RED}}logo-svg needs '$tool' but cannot find it in PATH ($hint){{NORMAL}}"
            exit 1
        fi
    done
    if [[ ! -f "$src" ]]; then
        echo "{{RED}}logo-svg needs $src, the editable source, but it is missing{{NORMAL}}"
        exit 1
    fi
    # without Futura, Inkscape quietly draws the text with a substitute font.
    # grep reads the whole list on purpose: grep -q exits early, and pipefail
    # then reports fc-list's SIGPIPE as a failure.
    if command -v fc-list >/dev/null 2>&1; then
        if ! fc-list | grep -i futura >/dev/null; then
            echo "{{RED}}logo-svg needs the Futura font, or Inkscape draws the text with a substitute{{NORMAL}}"
            exit 1
        fi
    else
        echo "{{YELLOW}}fc-list is not in PATH, so logo-svg cannot check for the Futura font{{NORMAL}}"
    fi
    inkscape "$src" --export-text-to-path --export-plain-svg --export-filename="$dest"
    xmllint --noout "$dest"
    echo "{{GREEN}}Regenerated $dest from $src{{NORMAL}}"

# export static/logo/fini_logo.svg to a 500x500 PNG (aspect kept, transparent padding)
[group('Logo')]
logo-png:
    #!/usr/bin/env bash
    set -euo pipefail
    src="static/logo/fini_logo.svg"
    dest="static/logo/fini_logo.png"
    hint="try: brew install librsvg imagemagick (macOS)"
    hint+=" or apt install librsvg2-bin imagemagick (Debian/Ubuntu)"
    for tool in rsvg-convert magick; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            echo "{{RED}}logo-png needs '$tool' but cannot find it in PATH ($hint){{NORMAL}}"
            exit 1
        fi
    done
    rsvg-convert --width 500 --height 500 --keep-aspect-ratio "$src" \
        | magick - -background none -gravity center -extent 500x500 "$dest"
    echo "{{GREEN}}Exported $dest ($(magick identify -format '%wx%h' "$dest")){{NORMAL}}"

# Verify a release's cosign signature, SLSA provenance, and GitHub attestations (defaults to latest)
# Usage: just verify-release [v2026.10]
# The default resolves the latest non-prerelease release (gh release view
# skips prereleases), so verifying a throwaway -rc tag requires passing it
# explicitly.
[group('Release')]
verify-release TAG=`gh release view --repo fini-net/www-fini-net --json tagName -q .tagName`:
    #!/usr/bin/env bash
    set -euo pipefail

    TAG="{{TAG}}"
    REPO="fini-net/www-fini-net"
    BUNDLE="www-fini-net-${TAG}.tar.gz"
    BASE="https://github.com/${REPO}/releases/download/${TAG}"

    echo "{{BLUE}}Verifying release ${TAG} for ${REPO}...{{NORMAL}}"

    # Check required tools
    for tool in cosign slsa-verifier curl gh; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            echo "{{RED}}Error: '$tool' not found. Install with: brew install $tool{{NORMAL}}"
            exit 1
        fi
    done

    # The attestation flags need a recent gh: --signer-workflow arrived
    # in 2.51.0, --source-ref in 2.68.0 (the hard floor - older gh exits
    # with an unknown-flag error). Versions before 2.102.0 also compare
    # these exact flags loosely (regex/prefix matching, case-insensitive
    # refs - see SECURITY.md), which silently weakens the pinning, so
    # warn instead of fail there. Keep these floors in sync with
    # SECURITY.md's "Verify the GitHub-native attestation" section.
    read -r GH_MAJOR GH_MINOR <<<"$(gh --version | sed -n 's/^gh version \([0-9][0-9]*\)\.\([0-9][0-9]*\)\..*/\1 \2/p')"
    if [[ -z "${GH_MAJOR:-}" ]]; then
        echo "{{RED}}Error: could not parse gh version from: $(gh --version | head -1){{NORMAL}}"
        exit 1
    fi
    if (( GH_MAJOR < 2 || (GH_MAJOR == 2 && GH_MINOR < 68) )); then
        echo "{{RED}}Error: gh 2.68.0+ required for the attestation flags (found $(gh --version | head -1)){{NORMAL}}"
        exit 1
    fi
    if (( GH_MAJOR == 2 && GH_MINOR < 102 )); then
        echo "{{YELLOW}}Warning: gh 2.102.0+ recommended - older versions compare the signer/source flags loosely (see SECURITY.md){{NORMAL}}"
    fi

    WORKDIR="$(mktemp -d)"
    trap 'rm -rf "$WORKDIR"' EXIT
    cd "$WORKDIR"

    echo "{{GREEN}}Downloading assets for ${TAG}...{{NORMAL}}"
    # Use --fail so curl exits non-zero on 4xx/5xx (e.g. 404) instead of
    # silently saving the GitHub "Not Found" error page, which later makes
    # cosign choke with "invalid character 'N' looking for beginning of value".
    for ASSET in "${BUNDLE}" "${BUNDLE}.bundle" "${BUNDLE}.sbom.json" "multiple.intoto.jsonl" "checksums.txt"; do
        if ! curl --fail --location --output "${ASSET}" "${BASE}/${ASSET}"; then
            echo "{{RED}}Error: failed to download ${BASE}/${ASSET} (HTTP error).{{NORMAL}}"
            echo "{{RED}}       Release ${TAG} may have no signed assets attached.{{NORMAL}}"
            echo "{{RED}}       Check: gh release view ${TAG} --repo ${REPO} --json assets -q '.assets[].name'{{NORMAL}}"
            exit 1
        fi
    done

    echo "{{GREEN}}Verifying cosign keyless signature...{{NORMAL}}"
    # Exact-match identity (not regexp): the workflow ref is always a tag
    # here, so the identity is fully known - no wildcarded dots or
    # unanchored matching.
    cosign verify-blob \
        --bundle "${BUNDLE}.bundle" \
        --certificate-identity "https://github.com/${REPO}/.github/workflows/release.yml@refs/tags/${TAG}" \
        --certificate-oidc-issuer "https://token.actions.githubusercontent.com" \
        "${BUNDLE}"

    echo "{{GREEN}}Verifying SLSA build provenance...{{NORMAL}}"
    slsa-verifier verify-artifact \
        --provenance-path multiple.intoto.jsonl \
        --source-uri "github.com/${REPO}" \
        --source-tag "${TAG}" \
        "${BUNDLE}"

    echo "{{GREEN}}Verifying GitHub-native attestations...{{NORMAL}}"
    # gh attestation verify prints nothing when not attached to a TTY but
    # still exits 0 on success - GH_FORCE_TTY keeps the output visible.
    # --signer-workflow pins the trust boundary to this release workflow,
    # --source-ref pins it to this tag, and --deny-self-hosted-runners
    # rejects attestations from runner environments outside GitHub's;
    # together they match the exact-identity cosign check above. Without
    # them, any workflow in the repo (or any ref of this one, or a
    # self-hosted run of it) could have produced the attestation.
    GH_FORCE_TTY=1 gh attestation verify "${BUNDLE}" \
        --repo "${REPO}" \
        --signer-workflow "${REPO}/.github/workflows/release.yml" \
        --source-ref "refs/tags/${TAG}" \
        --deny-self-hosted-runners
    # checksums.txt is itself an attestation subject; verifying it directly
    # means the file that pins the bundle digest is independently attested
    # (the SLSA step below verifies it as a subject separately).
    GH_FORCE_TTY=1 gh attestation verify checksums.txt \
        --repo "${REPO}" \
        --signer-workflow "${REPO}/.github/workflows/release.yml" \
        --source-ref "refs/tags/${TAG}" \
        --deny-self-hosted-runners
    # checksums.txt lists only the bundle, and the SLSA provenance covers
    # only the bundle and checksums.txt, so the GitHub-native attestation
    # is the SBOM's only integrity check. It is a subject there, so verify
    # it directly.
    GH_FORCE_TTY=1 gh attestation verify "${BUNDLE}.sbom.json" \
        --repo "${REPO}" \
        --signer-workflow "${REPO}/.github/workflows/release.yml" \
        --source-ref "refs/tags/${TAG}" \
        --deny-self-hosted-runners

    echo "{{GREEN}}Verifying checksums.txt...{{NORMAL}}"
    # checksums.txt is a SLSA subject alongside the bundle, so the
    # provenance attests it too - verifying it against the provenance
    # gives it trust beyond a same-release comparison, which only
    # catches corruption.
    slsa-verifier verify-artifact \
        --provenance-path multiple.intoto.jsonl \
        --source-uri "github.com/${REPO}" \
        --source-tag "${TAG}" \
        checksums.txt

    echo "{{GREEN}}Verifying bundle hash against checksums.txt...{{NORMAL}}"
    # With checksums.txt itself attested, regenerate the bundle hash
    # and compare against the (now trusted) file. awk matches the exact
    # filename - grep -E would treat the dots in the bundle name as
    # wildcards.
    EXPECTED="$(awk -v f="${BUNDLE}" '$2==f {print $1}' checksums.txt)"
    # sha256sum is GNU coreutils (absent on macOS); fall back to shasum -a 256
    if command -v sha256sum >/dev/null 2>&1; then
        ACTUAL="$(sha256sum "${BUNDLE}" | awk '{print $1}')"
    else
        ACTUAL="$(shasum -a 256 "${BUNDLE}" | awk '{print $1}')"
    fi
    if [[ "$EXPECTED" != "$ACTUAL" ]]; then
        echo "{{RED}}Checksum mismatch: expected $EXPECTED, got $ACTUAL{{NORMAL}}"
        exit 1
    fi

    echo "{{GREEN}}All signature and provenance checks passed for ${TAG}!{{NORMAL}}"
