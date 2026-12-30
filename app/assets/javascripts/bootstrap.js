jQuery.timeago.settings.allowFuture = true;
jQuery.extend(jQuery.timeago.settings.strings, jQuery(document.body).data("timeago-strings") || {});

jQuery(function() {
  $(".tooltip").tooltip();
  $("[rel=tooltip]").tooltip();

  $("#presents a:first").tab("show");

  $("#presents a").click(function(e) {
    e.preventDefault();
    $(this).tab("show");
  });
});
