#!/bin/bash
# Builds the signed APT repository into the folder given: ./build.sh _site
# Needs apt-ftparchive (package apt-utils), gpg with the signing key, and gh, signed in.
set -euo pipefail
shopt -s nullglob

here=$(cd "$(dirname "$0")" && pwd)
out=$1
keep=3   # releases of each project to offer
key=$(gpg --show-keys --with-colons "$here/key.asc" | awk -F: '$1 == "fpr" { print $10; exit }')

mkdir -p "$out/pool" "$out/dists/stable"
out=$(cd "$out" && pwd)
cp "$here"/debs/*.deb "$out/pool/" 2>/dev/null || true

grep -v -e '^#' -e '^$' "$here/projects.txt" | while read -r project; do
  gh api "repos/$project/releases?per_page=30" --jq "
    [.[] | select((.draft or .prerelease) | not) | [.assets[] | select(.name | endswith(\".deb\"))] | select(length > 0)][:$keep]
    | .[][] | [.name, .browser_download_url, (.digest // \"\")] | @tsv" |
  while IFS=$'\t' read -r name url digest; do
    echo "$project: $name"
    curl -fsSL --retry 3 -o "$out/pool/$name" "$url"
    if [[ $digest == sha256:* ]]; then
      echo "${digest#sha256:}  $out/pool/$name" | sha256sum --check --quiet
    fi
  done
done

cd "$out"
for arch in amd64 arm64; do
  dir=dists/stable/main/binary-$arch
  mkdir -p "$dir"
  apt-ftparchive --arch "$arch" packages pool > "$dir/Packages"
  gzip -9nk "$dir/Packages"
done
release=$(apt-ftparchive \
  -o APT::FTPArchive::Release::Origin=fexofenadine \
  -o APT::FTPArchive::Release::Label=fexofenadine \
  -o APT::FTPArchive::Release::Suite=stable \
  -o APT::FTPArchive::Release::Codename=stable \
  -o APT::FTPArchive::Release::Architectures="amd64 arm64" \
  -o APT::FTPArchive::Release::Components=main \
  release dists/stable)
echo "$release" > dists/stable/Release
gpg --batch --yes --local-user "$key" --clearsign -o dists/stable/InRelease dists/stable/Release
gpg --batch --yes --local-user "$key" --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release

# one file to add the repository with, the key included
{
  printf 'Types: deb\nURIs: https://fexofenadine.github.io/apt\nSuites: stable\nComponents: main\nSigned-By:\n'
  sed -e 's/^$/./' -e 's/^/ /' "$here/key.asc"
} > fexofenadine.sources
cp "$here/key.asc" "$here/index.html" .
touch .nojekyll

echo "packages:"
awk '/^Package:/ { p = $2 } /^Version:/ { print "  " p, $2 }' dists/stable/main/binary-amd64/Packages
