defmodule Reckon.OwnUnits do
  @moduledoc """
  Units that CLDR does not have, registered with Localize so that it converts
  and writes them as it does its own.

  | Unit | Worth | Written |
  |---|---|---|
  | `metric-horsepower` | 735.49875 watts | `PS` in German, `ch` in French, `CV` in Spanish |
  | `zentner` | 50 kilograms | `Zentner`, `Ztr.` in German |
  | `tsubo` | 400/121 square meters | `坪` |
  | `sho-jp` | 2401/1331 liters | `升` |
  | `go-jp` | a tenth of that | `合` |

  ## Starting

  The `:reckon` application registers them when it starts. Localize keeps them in
  a process of its own, so the `:localize` application has to be running first,
  as it is wherever `:reckon` is an ordinary dependency.

  A host that starts `Localize.Supervisor` in its own supervision tree, with
  `runtime: false` on `:localize` and `:reckon`, calls `register/0` once that
  supervisor is up. Without it these units are refused, and every other line is
  answered as before.

  """

  alias Localize.Unit
  alias Reckon.Language

  @sho 2401 / 1331

  @units %{
    "metric-horsepower" => %{
      base_unit: "watt",
      factor: 735.49875,
      category: "power"
    },
    "zentner" => %{
      base_unit: "kilogram",
      factor: 50.0,
      category: "mass"
    },
    "tsubo" => %{
      base_unit: "square-meter",
      factor: 400 / 121,
      category: "area"
    },
    "sho-jp" => %{
      base_unit: "liter",
      factor: @sho,
      category: "volume"
    },
    "go-jp" => %{
      base_unit: "liter",
      factor: @sho / 10,
      category: "volume"
    }
  }

  @doc """
  Registers the units with Localize.

  Registering them again changes nothing.

  ### Returns

  * `:ok`, or

  * `{:error, reason}` when Localize is not running.

  ### Examples

      iex> Reckon.OwnUnits.register()
      :ok

  """
  @spec register() :: :ok | {:error, String.t()}
  def register do
    Enum.reduce_while(@units, :ok, fn {name, definition}, :ok ->
      case Unit.define_unit(name, Map.put(definition, :display, display(name))) do
        :ok -> {:cont, :ok}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  # How an amount of it is written, in each language that has a word for it.
  defp display(unit) do
    for {language, %{^unit => patterns}} <- Language.table(:own_units_written), into: %{} do
      {language, %{long: patterns}}
    end
  end
end
