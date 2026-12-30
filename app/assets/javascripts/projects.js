$(document).ready(function() {
  $('#noprojects').hide();

  $('#filters').on("change", "input[type=checkbox]", function() {
    $('form#filters').submit();
  });

  $('#filters .filter-clear').on("click", function() {
    $(this).closest(".filter-group").find("input[type=checkbox]").prop("checked", false);
    $('form#filters').submit();
  });

  $(window).scroll(function() {
    if ($('.more').length == 0)
      return;

    if ($(window).scrollTop() + $(window).height() == $(document).height())
      $('.more').click();
  });
});
