import Config

# For Reckon's own development and tests. The configuration of a dependency is
# not read, so an application that uses Reckon has to say these for itself. The
# README has the ones that matter.
config :localize,
  default_locale: :en,
  supported_locales: [:en, :"en-AU", :"en-GB", :de, :fr, :es, :ja],
  allow_runtime_locale_download: true

config :ex_money,
  auto_start_exchange_rate_service: false

if config_env() in [:dev, :test] do
  # Localize's database knows the zone of a fixed offset, `6pm GMT+2`, and asks
  # `tz` for all the others.
  config :elixir, :time_zone_database, Localize.TimeZoneDatabase
  config :localize, :time_zone_database, Tz.TimeZoneDatabase
end

if config_env() == :test do
  config :logger, level: :warning
end
