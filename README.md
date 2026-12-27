# fexofenadine's APT repository

Linux packages of my projects, for Debian 12, Ubuntu 22.04, Mint 21 and anything newer based on them.

## Add it

```bash
sudo curl -fsSLo /etc/apt/sources.list.d/fexofenadine.sources https://fexofenadine.github.io/apt/fexofenadine.sources
sudo apt update
```

Then install what you want, and it updates with the rest of your system:

```bash
sudo apt install cbzlab
```

| Package | What it is |
|---|---|
| `cbzlab` | [cbzLab](https://github.com/fexofenadine/cbzLab), a metadata editor for comic book archives (from its first release after 3.4.0) |

To remove the repository, delete `/etc/apt/sources.list.d/fexofenadine.sources`.

## How it works

`build.sh` collects the `.deb` files from the last three releases of each project in `projects.txt` that has any,
plus any in `debs/`, then indexes and signs them. The `publish` workflow runs it daily, on every push, and on
request, and puts the result on GitHub Pages. No package is changed on the way.

To add a project, attach a `.deb` to its releases and add its name to `projects.txt`. To publish a new release
without waiting for the daily run: `gh workflow run publish.yml -R fexofenadine/apt`.

The index is signed with the key in `key.asc`; the private half is the repository secret `APT_SIGNING_KEY`.
