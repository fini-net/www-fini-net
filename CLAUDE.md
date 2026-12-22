# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a Hugo-based static website for FINI (Flamingo Internet Navigators) consulting services. The site is built from converted TWiki content using Hugo with the Blowfish theme and deployed via GitHub Pages.

## Commands

### Essential Development Commands

- `just justsync` - Sync justfiles from www-chicks-net (run this first to get all commands)
- `just server` - Run Hugo development server locally
- `just see-server` - Open browser to Hugo site and start server
- `just hugo` - Build the site (production build)

### Content Development

- `just post <branchname>` - Create a new blog post with timestamp
- `just branch <branchname>` - Start a new feature branch with timestamp

### Pull Request Workflow

- `just pr` - Create PR with automated checks and watch for completion
- `just prweb` - View current PR in web browser
- `just merge` - Merge PR and return to main branch
- `just sync` - Return to main branch and pull latest changes

### Legacy TWiki Conversion

- `just twiki2hugo` - Convert TWiki .txt files to Hugo Markdown
- `just fix_twiki_headers` - Convert TWiki headers to Hugo frontmatter

### Linting

- `markdownlint-cli2 **/*.md` - Lint markdown files (configured in .markdownlint.yml)

## Site Architecture

### Content Structure

- `content/EdgeReports/` - Blog posts and company reports
- `content/FiniServices/` - Service descriptions and offerings
- `content/Archive/` - Legacy content from TWiki conversion
- `content/TermsAndConditions/` - Legal documents

### Hugo Configuration

- `hugo.toml` - Main Hugo configuration, Blowfish theme imported as a Hugo module
- Homepage uses Blowfish's `landing` layout; FINI colors live in `assets/css/schemes/fini.css`
- Excludes .txt files (legacy TWiki format)
- Configured for GitHub Pages deployment
- `go.mod` is managed by Hugo modules, not Go. Theme imports are always marked
  `// indirect` because the repo has no Go source. This is expected; don't
  suggest `hugo mod tidy` to "fix" it, because tidy leaves it unchanged.

### Development Process

1. All work happens on feature branches created with `just branch <name>`
2. PRs are created with `just pr` which builds the site and creates automated PR
3. GitHub Actions run markdownlint, actionlint, and Checkov security scans
4. Site deploys automatically to GitHub Pages on merge to main

### Releases

- **Create release**: `just release v1.0.0` - Creates a GitHub release with
  auto-generated notes; the tag push triggers
  [`.github/workflows/release.yml`](.github/workflows/release.yml), which
  builds the site with the same Hugo command as the Pages deploy, bundles the
  output, signs the bundle with cosign (keyless, via GitHub OIDC), and attaches
  the bundle, checksums, SBOM, and SLSA provenance to the release
- **Verify release**: `just verify-release [v1.0.0]` - Verifies a release's
  cosign signature, SLSA provenance, GitHub attestations, and checksums
  (defaults to latest tag; see [SECURITY.md](.github/SECURITY.md) for manual
  verification steps)
- **SLSA generator version**: `release.yml` calls `slsa-framework/slsa-github-generator`
  by tag (`v2.1.0`), not by commit SHA, because a SHA pin breaks it. Renovate
  cannot bump it, so check upstream for a new release by hand
- **Keep the builds identical**: `release.yml` builds the bundle with the same
  Hugo version and command as `github-pages.yml`. Renovate bumps both version
  pins in one pull request, but a hand edit to one needs the same edit to the
  other, or the bundle stops matching what Pages deploys

### Key Files

- `justfile` - Local commands that import from www-chicks-net
- `.just/cache/` - Downloaded justfiles with full command suite
- `public/` - Generated Hugo site output
- `.markdownlint.yml` - Markdown linting configuration
- `.github/workflows/` - CI/CD pipeline definitions

## Content Guidelines

- Use Hugo frontmatter format (TOML) for metadata
- Images stored in `static/` directory
- Follow existing content structure patterns
- Legacy .txt files are ignored in builds but preserved for reference
