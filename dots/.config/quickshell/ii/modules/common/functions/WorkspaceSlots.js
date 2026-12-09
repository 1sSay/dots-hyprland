.pragma library

var firstDesktopId = 1;
var lastDesktopId = 10;
var widgetWorkspaceId = 11;

function isDesktop(id) {
    return Number.isInteger(id) && id >= firstDesktopId && id <= lastDesktopId;
}
