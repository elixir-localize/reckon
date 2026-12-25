defmodule Reckon.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/elixir-localize/reckon"

  def project do
    [
      app: :reckon,
      version: @version,
      name: "Reckon",
      source_url: @source_url,
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      description: description(),
      package: package(),
      docs: docs(),
      test_coverage: [ignore_modules: [~r/^Mix\.Tasks\./]],
      dialyzer: [
        plt_add_apps: [:mix],
        flags: [:error_handling, :unknown, :underspecs, :extra_return, :missing_return]
      ]
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # `mix/` has the task that writes `priv/words.exs`, which is for maintaining
  # this package and not for using it.
  defp elixirc_paths(:prod) do
    ["lib"]
  end

  defp elixirc_paths(:release) do
    ["lib"]
  end

  defp elixirc_paths(_dev_or_test) do
    ["lib", "mix"]
  end

  defp deps do
    [
      # The names a reader types for places, currencies, units, months and
      # calendars. A checkout beside this one until it is published, so that
      # the two can be worked on together.
      {:almanac, path: "../almanac"},

      # Localize supplies number, unit and date formatting and locale-aware
      # number parsing. Calendrical parses dates, times and intervals against
      # CLDR patterns, Tempo is the temporal value type, Unity is the unit
      # engine, Money is currency and finance, and Astro is the sun and moon.
      {:localize, "~> 1.14"},
      {:calendrical, "~> 2.6"},
      {:ex_tempo, "~> 2.7"},
      {:unity, "~> 1.1"},
      {:ex_money, "~> 6.2"},
      {:astro, "~> 2.10"},

      # UAX #29 word segmentation, with dictionaries for the scripts written
      # without spaces.
      {:unicode_string, "~> 2.3"},
      {:gettext, "~> 1.0"},
      {:telemetry, "~> 1.0"},
      {:ex_doc, "~> 0.38", only: [:dev, :release], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  # Neither the locale data nor the dictionaries are kept here. A locale without
  # data is answered in English and a Japanese line without a dictionary is one
  # word, so the tests fetch both before they start.
  defp aliases do
    [
      test: ["localize.download_locales", "unicode.string.download.dictionaries", "test"]
    ]
  end

  defp description do
    "A calculator that reads a line the way somebody would write it, in their own language: " <>
      "numbers, units, money, dates, time zones, recurrences, and the sun and moon."
  end

  defp package do
    [
      maintainers: ["Kip Cole"],
      licenses: ["Apache-2.0", "Unicode-3.0"],
      links: links(),
      files: [
        "lib",
        "priv/words.exs",
        "priv/gettext",
        "mix.exs",
        "README*",
        "CHANGELOG*",
        "LICENSE*"
      ]
    ]
  end

  defp links do
    %{
      "GitHub" => @source_url,
      "Readme" => "#{@source_url}/blob/v#{@version}/README.md",
      "Changelog" => "#{@source_url}/blob/v#{@version}/CHANGELOG.md"
    }
  end

  defp docs do
    [
      source_ref: "v#{@version}",
      main: "readme",
      extras: ["README.md", "CHANGELOG.md", "LICENSE.md"],
      formatters: ["html", "markdown"],
      groups_for_modules: groups_for_modules()
    ]
  end

  # The tree a line is parsed into is not a public API, so the modules that make
  # and read it are under Internals.
  defp groups_for_modules do
    [
      Sheets: [
        Reckon.Line,
        Reckon.Sheet,
        Reckon.Value
      ],
      Presentation: [
        Reckon.Highlight,
        Reckon.Locales,
        Reckon.Refusal,
        Reckon.Telemetry,
        Reckon.Timeline
      ],
      Internals: [
        ~r/^Reckon\.(?!Line$|Sheet$|Value$|Highlight$|Locales$|Refusal$|Telemetry$|Timeline$)/
      ]
    ]
  end
end
