The Flatpak manifest for the GitHub Actions build. It builds the tag in `sources`; the CI replaces it with the
checkout. Remove this folder when the Flathub repository `flathub/io.github.jmlich.confla` exists.

To build and install the app locally, run:
```
flatpak-builder --user --install --force-clean build-dir io.github.jmlich.confla.json
```

To run the app, run:
```
flatpak run io.github.jmlich.confla
```
