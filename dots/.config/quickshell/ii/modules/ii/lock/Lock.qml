pragma ComponentBehavior: Bound

import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.panels.lock
import qs.modules.common.widgets

LockScreen {
    id: root

    // Cover the active desktop while the session is locked, including while the wallpaper loads.
    sessionLockSurface: WlSessionLockSurface {
        color: {
            const background = Appearance.colors.colLayer0;
            return Qt.rgba(background.r, background.g, background.b, 1);
        }

        StyledImage {
            id: wallpaper
            anchors.fill: parent
            visible: !blurredWallpaper.active
            fillMode: Image.PreserveAspectCrop
            source: {
                const background = Config.options.background;
                const safety = Config.options.workSafety;
                if (safety.enable.wallpaper && StringUtils.stringListContainsSubstring(background.wallpaperPath, safety.triggerCondition.fileKeywords))
                    return "";

                return background.wallpaperPath.endsWith(".mp4") ? background.thumbnailPath : background.wallpaperPath;
            }
        }

        Loader {
            id: blurredWallpaper
            anchors.fill: parent
            active: Config.options.lock.blur.enable && wallpaper.status === Image.Ready
            sourceComponent: GaussianBlur {
                source: wallpaper
                radius: Config.options.lock.blur.radius
                samples: radius * 2 + 1
            }
        }

        Loader {
            anchors.fill: parent
            active: GlobalStates.screenLocked
            sourceComponent: root.lockSurface
        }
    }

    lockSurface: LockSurface {
        context: root.context
    }
}
