# Cinnamon Grid Switcher

A grid layout for the native Cinnamon thumbnail Alt+Tab switcher. In the recovered v1.3 release, the layout adapts to the number of windows, highlights selection and adds close buttons.

The original v1.0, v1.1, v1.2 and v1.3 shell scripts have been retained. The latest embedded JavaScript is also present under `src/` alongside the original extension metadata. A new standalone installer installs the latest code directly, without requiring an older version.

## Install

    bash install.sh

Enable **Grid Window Switcher** in Cinnamon's Extensions settings. The installer backs up any existing copy and sets the native app-switcher style to thumbnails. Intended for Cinnamon 6.6. The extension modifies private Cinnamon app-switcher APIs, so compatibility with other versions is not guaranteed.

## Recovery

The historical scripts are kept for reference. `update-grid-switcher-v1.3.sh` expects the extension to be installed already; the new `install.sh` does not. Disable the extension in Cinnamon to return to the default switcher. The recovered scripts and latest extension were syntax-checked, not live-tested.

## Source and licensing

Recovered project source; no explicit license was present in the recovered files. No new license is granted by this publication. External dependencies remain separate and subject to their own terms. No third-party packages or binaries are bundled.
