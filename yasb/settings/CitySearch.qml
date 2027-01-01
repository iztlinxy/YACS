import QtQml
import Yasb

// The native results carry no query ID. Only submit the latest edit after
// the previous lookup finishes, and hide its results while an edit is queued.
QtObject {
    required property WeatherForecast forecast
    property string query: ""
    property string submitted: ""
    readonly property bool searching: forecast.searching
    readonly property bool busy: searching || submitted !== query
    readonly property string error: busy || query.length < 2 ? "" : forecast.searchError
    readonly property var results: busy || error || query.length < 2 ? [] : forecast.searchResults

    function search(text: string) {
        query = text.trim()
        if (!searching) submit()
    }
    function submit() {
        if (searching || submitted === query) return
        submitted = query
        forecast.search(query)
    }
    onSearchingChanged: if (!searching && submitted !== query) Qt.callLater(submit)
}
