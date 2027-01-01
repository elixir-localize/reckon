defmodule Reckon.MixProject do
  use Mix.Project

  @version "0.2.1"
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
      escript: escript(),
      description: description(),
      package: package(),
      docs: docs(),
      test_coverage: [ignore_modules: [~r/^Mix\.Tasks\./]],
      dialyzer: [
        plt_add_apps: [:iex, :mix],
        flags: [:error_handling, :unknown, :underspecs, :extra_return, :missing_return]
      ]
    ]
  end

  def application do
    [
      mod: {Reckon.Application, []},
      extra_applications: [:logger]
    ]
  end

  # `Reckon.CLI` starts the applications, once it has unpacked them from the escript with
  # the data named here, since they read it from files.
  defp escript do
    [
      main_module: Reckon.CLI,
      app: nil,
      include_priv_for: [
        :almanac,
        :astro,
        :exqlite,
        :localize,
        :reckon,
        :tempo_holidays,
        :tz,
        :unicode_string,
        :unicode_transform,
        :unity
      ]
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

  # The answers that the grammar's phrases should have are code the tests share.
  defp elixirc_paths(:test) do
    ["lib", "mix", "test/support"]
  end

  defp elixirc_paths(_dev) do
    ["lib", "mix"]
  end

  defp deps do
    [
      # The names a reader types for places, currencies, units, months and
      # calendars.
      {:almanac, "~> 0.2 and >= 0.2.2"},

      # What Almanac reads the coordinates of a city with. Without it `sunset in
      # Munich` is refused, since Munich has Berlin's time zone.
      {:exqlite, "~> 0.44", optional: true},

      # Localize supplies number, unit and date formatting and locale-aware
      # number parsing. Calendrical parses dates, times and intervals against
      # CLDR patterns, Tempo is the temporal value type, Unity is the unit
      # engine, Money is currency and finance, and Astro is the sun and moon.
      {:localize, "~> 1.19"},
      {:calendrical, "~> 2.6 and >= 2.6.1"},
      {:ex_tempo, "~> 2.13"},
      {:unity, "~> 1.5"},
      {:ex_money, "~> 6.6"},
      {:astro, "~> 2.12"},

      # The days that have a name, in every territory.
      {:tempo_holidays, "~> 0.7"},

      # UAX #29 word segmentation, with dictionaries for the scripts written
      # without spaces.
      {:unicode_string, "~> 2.5"},
      {:gettext, "~> 1.1"},
      {:telemetry, "~> 1.4 and >= 1.4.3"},
      {:ex_doc, "~> 0.40 and >= 0.40.5", only: [:dev, :release], runtime: false},
      {:credo, "~> 1.7 and >= 1.7.19", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4 and >= 1.4.9", only: [:dev, :test], runtime: false}
    ]
  end

  # Neither the locale data nor the dictionaries are kept here. A locale without
  # data is answered in English and a Japanese line without a dictionary is one
  # word, so both are fetched before the tests start and an escript is built.
  defp aliases do
    [
      test: ["localize.download_locales", "unicode.string.download.dictionaries", "test"],
      "escript.build": [
        "localize.download_locales",
        "unicode.string.download.dictionaries",
        "escript.build"
      ]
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
      # `config` is for the escript, which `mix escript.install` builds in the package.
      files: [
        "lib",
        "config",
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
      extras: ["README.md", "guides/grammar.md", "CHANGELOG.md", "LICENSE.md"],
      formatters: ["html", "markdown"],
      groups_for_modules: groups_for_modules()
    ]
  end

  # The grammar and the tree of a line are public. The parser and its own tree
  # are not.
  defp groups_for_modules do
    [
      Sheets: [
        Reckon.Line,
        Reckon.Sheet,
        Reckon.Value
      ],
      Units: [
        Reckon.OwnUnits
      ],
      "Command line": [
        Reckon.CLI,
        Reckon.Repl
      ],
      Presentation: [
        Reckon.Highlight,
        Reckon.Locales,
        Reckon.Refusal,
        Reckon.Telemetry,
        Reckon.Timeline
      ],
      Grammar: [
        Reckon.Grammar,
        Reckon.Language,
        Reckon.Tree
      ],
      Internals: [
        ~r/^Reckon\.(?!CLI$|Repl$|OwnUnits$|Line$|Sheet$|Value$|Highlight$|Locales$|Refusal$|Telemetry$|Timeline$|Grammar$|Language$|Tree$)/
      ]
    ]
  end
end
