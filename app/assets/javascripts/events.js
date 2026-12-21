(function() {
  function EventMap(mapElement) {
    this.mapElement = mapElement;
    this.view = new ol.View({
      center: ol.proj.transform([0, 18], "EPSG:4326", "EPSG:3857"),
      zoom: 2
    });

    this.map = new ol.Map({
      layers: [
        new ol.layer.Tile({ source: new ol.source.OSM() })
      ],
      target: this.mapElement,
      view: this.view
    });

    var latitude = $(this.mapElement).data("latitude");
    var longitude = $(this.mapElement).data("longitude");

    if (latitude != null && longitude != null) {
      latitude = parseFloat(latitude, 10);
      longitude = parseFloat(longitude, 10);
      this.zoomTo(latitude, longitude, 14);
      this.setupPicker(latitude, longitude);
    } else {
      this.setLocationToGeolocation();
    }
  }

  EventMap.prototype.setupPicker = function(latitude, longitude) {
    var self = this;

    if ($(this.mapElement).data("map-picker")) {
      this.pin = new ol.Overlay({
        position: ol.proj.transform([longitude, latitude], "EPSG:4326", "EPSG:3857"),
        element: $(".pin")[0]
      });

      this.map.addOverlay(this.pin);

      this.setForm(longitude, latitude);

      this.map.on("click", function(evt) {
        var coordinate = evt.coordinate;
        self.pin.setPosition(evt.coordinate);
        var lonlat = ol.proj.transform(coordinate, "EPSG:3857", "EPSG:4326");
        self.setForm(lonlat[0], lonlat[1]);
      });
    }
  };

  EventMap.prototype.setForm = function(longitude, latitude) {
    $("#event_longitude").val(longitude);
    $("#event_latitude").val(latitude);
  };

  EventMap.prototype.zoomTo = function(latitude, longitude, zoom) {
    if (zoom == null) {
      zoom = 12;
    }

    this.view.setCenter(ol.proj.transform([longitude, latitude], "EPSG:4326", "EPSG:3857"));
    this.view.setZoom(zoom);
  };

  EventMap.prototype.locationSuccess = function(position) {
    this.zoomTo(position.coords.latitude, position.coords.longitude);
    this.setupPicker(position.coords.latitude, position.coords.longitude);
  };

  EventMap.prototype.locationFail = function() {
    this.setupPicker(0, 0);
  };

  EventMap.prototype.setLocationToGeolocation = function() {
    if (navigator.geolocation) {
      navigator.geolocation.getCurrentPosition(
        this.locationSuccess.bind(this),
        this.locationFail.bind(this)
      );
    } else {
      this.locationFail();
    }
  };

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

    function configureDateTimePicker(selector, maxDate) {
      $(selector).datetimepicker({
        lang: pickerLanguage,
        minDate: currentYear + "/12/01",
        maxDate: maxDate,
        startDate: currentYear + "/12/01",
        allowTimes: allowTimes
      });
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

    configureDateTimePicker(".js-datetimepicker", currentYear + "/12/25");
    configureDateTimePicker(".js-contribution-datetimepicker", currentYear + "/12/24");

    $(".map").each(function() {
      var map = new EventMap(this);

      $(".js-pins .pin").each(function() {
        var latitude = $(this).data("latitude");
        var longitude = $(this).data("longitude");

        if (latitude != null && longitude != null) {
          latitude = parseFloat(latitude, 10);
          longitude = parseFloat(longitude, 10);

          var overlay = new ol.Overlay({
            position: ol.proj.transform([longitude, latitude], "EPSG:4326", "EPSG:3857"),
            element: this
          });

          map.map.addOverlay(overlay);
        }
      });
    });

    if ($(".toggle-past-events").length) {
      $(".toggle-past-events").click(function() {
        var pastEvents = $(".past-events");
        var spanTxt = $(".toggle-past-events").children("span");

        if (pastEvents.hasClass("hidden")) {
          pastEvents.removeClass("hidden");
          spanTxt.text("Hide");
        } else {
          pastEvents.addClass("hidden");
          spanTxt.text("Show");
        }
      });
    }
  });
}());
