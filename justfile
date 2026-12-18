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
