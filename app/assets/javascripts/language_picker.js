// Searchable dropdown with chips over the server-rendered language checkboxes.
(function($) {
  var REMOVE_ICON = '<svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true" focusable="false">' +
    '<path d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.75.75 0 1 1 1.06 1.06L9.06 8l3.22 3.22a.75.75 0 1 1-1.06 1.06L8 9.06l-3.22 3.22a.75.75 0 0 1-1.06-1.06L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06Z"></path>' +
    '</svg>';

  function normalize(text) {
    return $.trim(text).toLowerCase();
  }

  function LanguagePicker(element) {
    this.$root = $(element);
    this.$field = this.$root.find('.language-picker-field');
    this.$chips = this.$root.find('.language-picker-chips');
    this.$search = this.$root.find('.language-picker-search');
    this.$panel = this.$root.find('.language-picker-panel');
    this.$options = this.$panel.find('.language-picker-option');
    this.$empty = this.$panel.find('.language-picker-empty');
    this.removeLabel = this.$root.data('remove-label') || 'Remove %{language}';

    this.$root.addClass('is-enhanced');
    this.renderChips();
    this.bind();
  }

  LanguagePicker.prototype.bind = function() {
    var picker = this;

    // Click too: after Escape the input keeps focus, so focus won't fire again.
    this.$search.on('focus click', function() { picker.open(); });
    this.$search.on('input', function() {
      picker.open();
      picker.filter(this.value);
    });
    this.$search.on('keydown', function(e) { picker.onSearchKeydown(e); });

    // Clicking the empty part of the field focuses the search input.
    this.$field.on('mousedown', function(e) {
      if (e.target === this || $(e.target).is('.language-picker-chips')) {
        e.preventDefault();
        picker.$search.trigger('focus');
      }
    });

    this.$panel.on('change', 'input[type=checkbox]', function() { picker.renderChips(); });
    this.$panel.on('keydown', 'input[type=checkbox]', function(e) { picker.onOptionKeydown(e, this); });

    this.$chips.on('click', '.language-chip', function() {
      var language = $(this).data('language');
      picker.checkboxFor(language).prop('checked', false).trigger('change');
      picker.$search.trigger('focus');
    });

    // Close on click, not mousedown, so the Save button doesn't move mid-click.
    var pointerDown = false;
    $(document).on('mousedown.languagePicker', function() { pointerDown = true; });
    $(document).on('mouseup.languagePicker', function() {
      setTimeout(function() { pointerDown = false; }, 0);
    });
    $(document).on('click.languagePicker', function(e) {
      pointerDown = false;
      if (!$.contains(picker.$root[0], e.target)) {
        picker.close();
      }
    });
    $(document).on('focusin.languagePicker', function(e) {
      if (!pointerDown && !$.contains(picker.$root[0], e.target)) {
        picker.close();
      }
    });
  };

  LanguagePicker.prototype.open = function() {
    if (this.$root.hasClass('is-open')) { return; }
    this.$root.addClass('is-open');
    this.$search.attr('aria-expanded', 'true');
  };

  LanguagePicker.prototype.close = function() {
    if (!this.$root.hasClass('is-open')) { return; }
    this.$root.removeClass('is-open');
    this.$search.attr('aria-expanded', 'false');
  };

  LanguagePicker.prototype.filter = function(query) {
    var needle = normalize(query);
    var matches = 0;

    this.$options.each(function() {
      var $option = $(this);
      var match = !needle || normalize($option.data('language').toString()).indexOf(needle) !== -1;
      $option.toggleClass('is-hidden', !match);
      if (match) { matches++; }
    });

    this.$empty.prop('hidden', matches > 0);
    this.$panel.scrollTop(0);
  };

  LanguagePicker.prototype.visibleCheckboxes = function() {
    return this.$options.not('.is-hidden').find('input[type=checkbox]');
  };

  LanguagePicker.prototype.checkboxFor = function(language) {
    return this.$options.filter(function() {
      return $(this).data('language').toString() === language.toString();
    }).find('input[type=checkbox]');
  };

  // Exact name first, then a name starting with the query, then any substring match.
  LanguagePicker.prototype.bestMatch = function(query) {
    var needle = normalize(query);
    var exact, prefix, substring;

    if (!needle) { return null; }

    this.$options.not('.is-hidden').each(function() {
      var name = normalize($(this).data('language').toString());
      if (name === needle) { exact = this; return false; }
      if (!prefix && name.indexOf(needle) === 0) { prefix = this; }
      if (!substring) { substring = this; }
    });

    var option = exact || prefix || substring;
    return option ? $(option).find('input[type=checkbox]') : null;
  };

  LanguagePicker.prototype.onSearchKeydown = function(e) {
    var $best;

    // Leave keys to the IME while it is composing.
    if (e.originalEvent && (e.originalEvent.isComposing || e.originalEvent.keyCode === 229)) {
      return;
    }

    switch (e.key) {
      case 'ArrowDown':
        e.preventDefault();
        this.open();
        this.visibleCheckboxes().first().trigger('focus');
        break;
      case 'Enter':
        e.preventDefault();
        $best = this.bestMatch(this.$search.val());
        if ($best) {
          $best.prop('checked', !$best.prop('checked')).trigger('change');
          this.$search.val('');
          this.filter('');
        }
        break;
      case 'Escape':
        if (this.$search.val()) {
          this.$search.val('');
          this.filter('');
        } else {
          this.close();
        }
        break;
      case 'Backspace':
        if (!this.$search.val() && !(e.originalEvent && e.originalEvent.repeat)) {
          this.$chips.find('.language-chip').last().trigger('click');
        }
        break;
    }
  };

  LanguagePicker.prototype.onOptionKeydown = function(e, checkbox) {
    var $visible = this.visibleCheckboxes();
    var index = $visible.index(checkbox);

    switch (e.key) {
      case 'ArrowDown':
        e.preventDefault();
        $visible.eq(Math.min(index + 1, $visible.length - 1)).trigger('focus');
        break;
      case 'ArrowUp':
        e.preventDefault();
        if (index === 0) {
          this.$search.trigger('focus');
        } else {
          $visible.eq(index - 1).trigger('focus');
        }
        break;
      case 'Enter':
        e.preventDefault();
        $(checkbox).prop('checked', !checkbox.checked).trigger('change');
        break;
      case 'Escape':
        e.preventDefault();
        this.$search.trigger('focus');
        this.close();
        break;
    }
  };

  LanguagePicker.prototype.renderChips = function() {
    var picker = this;
    var chips = this.$options.filter(function() {
      return $(this).find('input[type=checkbox]').prop('checked');
    }).map(function() {
      var $option = $(this);
      var language = $option.data('language').toString();
      var $chip = $('<button type="button" class="language-chip"></button>')
        .attr('data-language', language)
        .attr('aria-label', picker.removeLabel.replace('%{language}', language));

      // The option's class (e.g. "ruby") gives the swatch its language colour.
      $chip.append($('<span aria-hidden="true"></span>').attr('class', $option.attr('class').replace('language-picker-option', '').replace('is-hidden', '')).append('<span class="language language-swatch"></span>'));
      $chip.append($('<span class="language-chip-name"></span>').text(language));
      $chip.append(REMOVE_ICON);

      return $('<li></li>').append($chip)[0];
    });

    this.$chips.empty().append(chips);
    this.$root.toggleClass('has-selection', chips.length > 0);
  };

  $(function() {
    $('[data-language-picker]').each(function() {
      new LanguagePicker(this);
    });
  });
})(jQuery);
