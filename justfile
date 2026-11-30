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
    cp build/assets/icon-*.png build/assets/mini-*.png docs/assets/
    for t in swiss night vinyl; do cp build/assets/loading-$t.png docs/assets/; done
    ./scripts/render-widgets.sh

# Copy the Windows loading screens and icons into the Windows app
windows-assets: build
    for t in swiss night vinyl; do cp build/assets/loading-$t-windows.png windows/Yampir/Assets/loading-$t.png; done
    for t in swiss night vinyl; do ./scripts/make-ico.py windows/Yampir/Assets/icon-$t.ico build/assets/win-icon-$t-{16,20,24,32,40,48,64,256}.png; done
    cp windows/Yampir/Assets/icon-swiss.ico windows/Yampir/Assets/AppIcon.ico

# Remove build output
clean:
    rm -rf .build build
