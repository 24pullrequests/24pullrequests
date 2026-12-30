$(document).ready(function() {
  $('#filters').on("change", "input[type=checkbox]", function() {
    $('form#filters').submit();
  });

  $('#filters .filter-clear').on("click", function() {
    $(this).closest(".filter-group").find("input[type=checkbox]").prop("checked", false);
    $('form#filters').submit();
  });
});
