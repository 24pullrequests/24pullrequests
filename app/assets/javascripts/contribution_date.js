// The server renders created_at in UTC. The field shows it in the browser's
// time zone, and a hidden input submits the picked time as a UTC ISO 8601
// string so Rails gets the same instant.
$(function() {
  function pad(number) {
    return (number < 10 ? "0" : "") + number;
  }

  function parse(value, utc) {
    var match = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})/.exec(value || "");
    if (!match) {
      return null;
    }

    var parts = [Number(match[1]), Number(match[2]) - 1, Number(match[3]), Number(match[4]), Number(match[5])];
    if (utc) {
      return new Date(Date.UTC(parts[0], parts[1], parts[2], parts[3], parts[4]));
    }
    return new Date(parts[0], parts[1], parts[2], parts[3], parts[4]);
  }

  function toLocalValue(date) {
    return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate()) +
      "T" + pad(date.getHours()) + ":" + pad(date.getMinutes());
  }

  $(".js-contribution-date").each(function() {
    var input = this;
    var hidden = $('<input type="hidden">').attr("name", input.name).prop("disabled", input.disabled);

    $(input).removeAttr("name").after(hidden);

    // After the browser restores the form on back navigation the value is already local.
    if (input.value === $(input).data("utc")) {
      var date = parse(input.value, true);
      if (date) {
        input.value = toLocalValue(date);
      }
    }

    $(input).closest("form").on("submit", function() {
      var picked = parse(input.value, false);
      hidden.val(picked ? picked.toISOString() : input.value);
    });
  });
});
