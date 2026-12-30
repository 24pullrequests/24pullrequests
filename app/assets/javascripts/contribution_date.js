(function() {
  $(function() {
    var allowTimes = [];
    var currentYear = (new Date()).getFullYear().toString();
    var quarters = ["00", "15", "30", "45"];

    for (var hour = 0; hour <= 23; hour++) {
      for (var i = 0; i < quarters.length; i++) {
        allowTimes.push(hour + ":" + quarters[i]);
      }
    }

    // Map the page language to one of the picker's built-in translations
    var pickerLanguages = ['ar', 'ro', 'id', 'bg', 'fa', 'ru', 'uk', 'en', 'el', 'de', 'nl', 'tr', 'fr', 'es', 'th', 'pl', 'pt', 'ch', 'se', 'kr', 'it', 'da', 'no', 'ja', 'vi', 'sl', 'cs', 'hu', 'az', 'bs', 'ca', 'et', 'eu', 'fi', 'gl', 'hr', 'ko', 'lt', 'lv', 'mk', 'mn', 'sk', 'sq', 'sr', 'sv', 'zh', 'he'];
    var pageLanguage = (document.documentElement.lang || 'en').toLowerCase();
    var pickerLanguage = { 'nb': 'no', 'pt-br': 'pt', 'zh-hans': 'ch', 'zh-hant': 'zh' }[pageLanguage] || pageLanguage.split('-')[0];
    if ($.inArray(pickerLanguage, pickerLanguages) === -1) {
      pickerLanguage = 'en';
    }

    function pad(number) {
      return (number < 10 ? "0" : "") + number;
    }

    // Reads "2026/12/10 15:30" (picker), "2026-12-10 15:30:00" (server) or
    // "2026-12-10T04:30:00.000Z" (an earlier submit). A trailing Z always
    // means UTC, whatever the utc argument says.
    function parseDateTime(value, utc) {
      var trimmed = $.trim(value || "");
      var match = /^(\d{4})[\/-](\d{1,2})[\/-](\d{1,2})[ T](\d{1,2}):(\d{2})/.exec(trimmed);
      if (!match) {
        return null;
      }

      utc = utc || /Z$/.test(trimmed);

      var parts = [Number(match[1]), Number(match[2]) - 1, Number(match[3]), Number(match[4]), Number(match[5])];
      if (utc) {
        return new Date(Date.UTC(parts[0], parts[1], parts[2], parts[3], parts[4]));
      }
      return new Date(parts[0], parts[1], parts[2], parts[3], parts[4]);
    }

    // The server renders created_at in UTC. Show it in the browser's time
    // zone, then send it back as a UTC ISO 8601 string so Rails gets the
    // same instant the user picked.
    $(".js-contribution-datetimepicker").each(function() {
      var date = parseDateTime(this.value, true);
      if (date) {
        this.value = date.getFullYear() + "/" + pad(date.getMonth() + 1) + "/" + pad(date.getDate()) +
          " " + pad(date.getHours()) + ":" + pad(date.getMinutes());
      }
    });

    $(".js-contribution-datetimepicker").closest("form").on("submit", function() {
      $(this).find(".js-contribution-datetimepicker").each(function() {
        var date = parseDateTime(this.value, false);
        if (date) {
          this.value = date.toISOString();
        }
      });
    });

    $(".js-contribution-datetimepicker").datetimepicker({
      lang: pickerLanguage,
      minDate: currentYear + "/12/01",
      maxDate: currentYear + "/12/24",
      startDate: currentYear + "/12/01",
      allowTimes: allowTimes
    });
  });
}());
