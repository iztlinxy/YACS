import QtQuick

ListView {
    signal chosen(int index)

    function moveSelection(step: int) {
        // Changing currentIndex materializes offscreen delegates, including
        // separators at either end of a long provider result list.
        for (let attempt = 0; attempt < count; attempt++) {
            currentIndex = currentIndex < 0 ? (step > 0 ? 0 : count - 1)
                : (currentIndex + step + count) % count
            if (currentItem?.enabled) {
                positionViewAtIndex(currentIndex, ListView.Contain)
                return
            }
        }
        currentIndex = -1
    }

    function handleKey(key: int): bool {
        if (key === Qt.Key_Down || key === Qt.Key_Up) moveSelection(key === Qt.Key_Down ? 1 : -1)
        else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            if (currentIndex >= 0 && currentIndex < count && currentItem?.enabled) chosen(currentIndex)
        } else return false
        return true
    }
}
