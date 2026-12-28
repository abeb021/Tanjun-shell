import QtQuick

// Wheel scrolling for a Flickable, with a step the shell controls.
//
// A plain Flickable follows the wheel at Qt's own pace, which is slow on a mouse
// and uneven on a touchpad, and it only sees the event if nothing above the
// content swallows it. This sits on top of the flickable and passes every button
// through, so clicks and drags still reach it, but moves the content itself: one
// notch of a mouse wheel is `notchStep` pixels, a precise wheel or touchpad is
// followed with `pixelFactor`.
MouseArea {
    id: root

    property Flickable flick: null
    property real notchStep: 150
    property real pixelFactor: 2.0

    acceptedButtons: Qt.NoButton

    onWheel: wheel => {
        const f = root.flick;
        if (!f)
            return;
        let dx = 0;
        let dy = 0;
        if (wheel.pixelDelta.y !== 0)
            dy = -wheel.pixelDelta.y * root.pixelFactor;
        else if (wheel.angleDelta.y !== 0)
            dy = -wheel.angleDelta.y / 120 * root.notchStep;
        if (wheel.pixelDelta.x !== 0)
            dx = -wheel.pixelDelta.x * root.pixelFactor;
        else if (wheel.angleDelta.x !== 0)
            dx = -wheel.angleDelta.x / 120 * root.notchStep;

        let moved = false;
        const maxY = Math.max(0, f.contentHeight - f.height);
        if (dy !== 0 && maxY > 0) {
            const nextY = Math.max(0, Math.min(maxY, f.contentY + dy));
            if (nextY !== f.contentY) {
                if (typeof f.cancelFlick === "function")
                    f.cancelFlick();
                f.contentY = nextY;
                moved = true;
            }
        }
        // Only scroll horizontally where the Flickable actually allows it and
        // has content past its viewport; the sidebar's contentWidth == width,
        // so a horizontal wheel does not consume the event there.
        const allowX = f.flickableDirection !== Flickable.VerticalFlick;
        const maxX = Math.max(0, f.contentWidth - f.width);
        if (dx !== 0 && allowX && maxX > 0) {
            const nextX = Math.max(0, Math.min(maxX, f.contentX + dx));
            if (nextX !== f.contentX) {
                if (typeof f.cancelFlick === "function")
                    f.cancelFlick();
                f.contentX = nextX;
                moved = true;
            }
        }
        if (moved)
            wheel.accepted = true;
    }
}
