.pragma library

var widgetWorkspaceId = 11;

function slotForId(id) {
    return id >= widgetWorkspaceId ? id - 1 : id;
}

function idForSlot(slot) {
    return slot >= widgetWorkspaceId ? slot + 1 : slot;
}
