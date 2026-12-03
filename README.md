# MediathekView in Docker

[MediathekView](https://github.com/mediathekview/MediathekView) in a container,
used through your browser. The image is rebuilt and released automatically
whenever upstream tags a new version, so nobody has to bump it by hand.

Built on [jlesage/baseimage-gui](https://github.com/jlesage/docker-baseimage-gui)
(web UI via noVNC), for `linux/amd64` and `linux/arm64`.

## Usage

```sh
docker run -d --name mediathekview \
  -p 5800:5800 \
  -e TZ=Europe/Berlin \
  -v ./config:/config \
  -v ./downloads:/output \
  ghcr.io/timbmg/docker-mediathekview:latest
```

Then open <http://localhost:5800>. There's also a [compose.yaml](compose.yaml).

| Path      | Contents                                                       |
|-----------|----------------------------------------------------------------|
| `/config` | Settings, film list, history (`/config/.mediathek3`)           |
| `/output` | Downloads. New setups default to this; existing ones keep their configured folder |

| Variable              | Default       | Notes |
|-----------------------|---------------|-------|
| `USER_ID`, `GROUP_ID` | `1000`        | Should own the host folders you mount |
| `TZ`                  | `Etc/UTC`     | |
| `LANG`                | `en_US.UTF-8` | `de_DE.UTF-8`, `de_AT.UTF-8` and `de_CH.UTF-8` are also installed. Must be a UTF-8 locale, or titles with umlauts can't be saved |

Everything else (VNC access, web login, HTTPS, dark mode, …) is configured the
same way as any jlesage image; see the
[base image docs](https://github.com/jlesage/docker-baseimage-gui#environment-variables).

### Tags

`latest`, `15`, `15.0`, `15.0.0` and so on, following upstream's version. When
the image is rebuilt for the same upstream version (for example after a base
image update), the existing tags are moved to the new build.

## How the automatic releases work

[`release.yml`](.github/workflows/release.yml) runs every 3 hours. GitHub can't
notify a repo about tags in a repo it doesn't own, so it polls:

1. Compare the newest `x.y.z` tag of `mediathekview/MediathekView` with the
   `MEDIATHEKVIEW_VERSION` in the [Dockerfile](Dockerfile). Stop if there's
   nothing new, or if the Linux builds for the new tag aren't on
   download.mediathekview.de yet (the next run tries again).
2. Build the image, start it, and check that MediathekView comes up.
3. Push the multi-arch image to GHCR.
4. Commit the new version to the Dockerfile and create a GitHub release with
   upstream's changelog for that version.

Pushes to `main` that touch the Dockerfile or `rootfs/` rebuild the current
version, and pull requests are built and tested without being pushed. Dependabot
opens PRs for base image and action updates.

The image installs upstream's official Linux tarball and checks it against the
SHA-512 file published next to it.

## Setting up the repository

1. Push this to a public GitHub repo with `main` as the default branch. The first
   push should build and publish the current version and create its release; if
   it doesn't start, run the Release workflow once from the Actions tab.
2. GHCR packages start out private. Make it public under your profile →
   Packages → docker-mediathekview → Package settings → Change visibility.
3. If you protect `main`, let GitHub Actions push to it, or the version bump
   commit fails.

GitHub disables scheduled workflows in public repos after 60 days without any
activity in the repo. Each release commit counts, but upstream can go longer
than that between releases (14.5.0 → 15.0.0 took almost seven months). If that
happens, the Actions tab shows the workflow as disabled, and re-enabling it
there catches up on the next run.

## Building locally

```sh
docker build -t mediathekview .
docker build --build-arg MEDIATHEKVIEW_VERSION=14.5.0 -t mediathekview:14.5.0 .
```
