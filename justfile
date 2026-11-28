# Build build/Yampir.app (universal, with icon)
build:
    ./scripts/bundle.sh

# Build and launch the app
dev: build
    # macOS keeps running the old widget after a rebuild; restart it so the new one loads.
    -pkill -f YampirWidget.appex
    -killall chronod
    open build/Yampir.app

# Build the downloadable build/Yampir.dmg
dmg: build
    ./scripts/package.sh

# Copy rendered icons and screenshots into the website
site-assets: build
    mkdir -p docs/assets
    cp build/assets/icon-*.png build/assets/mini-*.png build/assets/loading-*.png docs/assets/
    ./scripts/render-widgets.sh

# Remove build output
clean:
    rm -rf .build build
