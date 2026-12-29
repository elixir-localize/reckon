import Config

# For Reckon's own development and tests, and for its escript. The configuration of a dependency is
# not read, so an application that uses Reckon has to say these for itself. The
# README has the ones that matter.
config :localize,
  default_locale: :en,
  supported_locales: [:en, :"en-AU", :"en-GB", :de, :fr, :es, :it, :ja],
  allow_runtime_locale_download: true

config :ex_money,
  auto_start_exchange_rate_service: false

# Localize's database knows the zone of a fixed offset, `6pm GMT+2`, and asks
# `tz` for all the others.
config :elixir, :time_zone_database, Localize.TimeZoneDatabase
config :localize, :time_zone_database, Tz.TimeZoneDatabase

# The escript answers on standard output, and has nothing to say of its own.
if config_env() == :prod do
  config :logger, level: :error
end

if config_env() == :test do
  config :logger, level: :warning
end
