defmodule Reckon.Grammar.Finance do
  @moduledoc """
  The rules for what is paid over a length of time, and for a tax with its rate
  beside it.

  """

  @weekly {:div, {:money, :EUR, 50}, {:unit, "week"}}
  @yearly {:div, {:money, :EUR, 60_000}, {:unit, "year"}}
  @monthly {:div, {:money, :EUR, 1000}, {:unit, "month"}}

  @doc false
  def rules do
    List.flatten([pay(), taxes()])
  end

  defp pay do
    [
      %{
        name: :pay_by_length,
        means: "an amount for each length of time",
        slots: [],
        said: %{
          en: ["€50 (a|per) week"],
          de: ["50 € (in der|die|pro) Woche"],
          fr: ["50 € (par|la) semaine"],
          it: ["50 € (a|alla) settimana"],
          es: ["50 € (a la|por|la) semana"],
          ja: ["週50ユーロ", "週給50ユーロ"]
        },
        tree: @weekly
      },
      %{
        name: :pay_for_length,
        means: "what an amount for each month comes to in a year",
        slots: [],
        said: %{
          en: ["€1,000 (a|per) month for (a|1) year"],
          de: ["1.000 € (im|pro) Monat für (ein|1) Jahr"],
          fr: ["1 000 € par mois pendant (un|1) an"],
          it: ["1.000 € al mese per (un|1) anno"],
          es: ["1.000 € (al|por) mes durante (un|1) año"],
          ja: ["月1000ユーロで1年", "月給1000ユーロで1年"]
        },
        tree: {:mul, @monthly, {:quantity, 1, "year"}}
      },
      %{
        name: :pay_by_another_length,
        means: "an amount for each year as one for each month",
        slots: [],
        said: %{
          en: ["€60,000 a year (per month|in monthly)"],
          de: ["60.000 € im Jahr pro Monat"],
          fr: ["60 000 € par an par mois"],
          it: ["60.000 € all'anno al mese"],
          es: ["60.000 € al año por mes"],
          ja: {:not_said, "written as a conversion, `60000ユーロ/年をユーロ/月で`"}
        },
        tree: {:convert, @yearly, {:div, {:currency, :EUR}, {:unit, "month"}}}
      },
      %{
        name: :hours_for_length,
        means: "what so many hours each day come to",
        slots: [],
        said: %{
          en: ["8 hours a day for (a|1) week"],
          de: ["8 Stunden (am|pro) Tag für (eine|1) Woche"],
          fr: ["8 heures par jour pendant (une|1) semaine"],
          it: ["8 ore al giorno per (una|1) settimana"],
          es: ["8 horas al día durante (una|1) semana"],
          ja: ["1日8時間で1週間"]
        },
        tree: {:mul, {:div, {:quantity, 8, "hour"}, {:unit, "day"}}, {:quantity, 1, "week"}}
      }
    ]
  end

  defp taxes do
    [
      %{
        name: :tax_at_rate,
        means: "how much a tax is, with its rate on the line",
        slots: [],
        said: %{
          en: ["VAT 20% on €100"],
          de: ["MwSt 20 % auf 100 €"],
          fr: ["TVA 20 % sur 100 €"],
          it: ["IVA 20% su 100 €"],
          es: ["IVA 20 % sobre 100 €"],
          ja: ["100ユーロの20%の消費税"]
        },
        tree: {:of, {:percent, 20}, {:money, :EUR, 100}}
      },
      %{
        name: :tax_added_at_rate,
        means: "an amount and the tax on it, with the rate on the line",
        slots: [],
        said: %{
          en: ["€100 (+|plus) VAT 20%", "€100 (+|plus) 20% VAT"],
          de: ["100 € (+|plus|zzgl.) 20 % MwSt"],
          fr: ["100 € + TVA 20 %", "100 € (+|plus) 20 % de TVA"],
          it: ["100 € + IVA 20%", "100 € (+|più) 20% [di] IVA"],
          es: ["100 € + IVA 20 %", "100 € (+|más) 20 % [de] IVA"],
          ja: ["100ユーロ + (20%消費税|消費税20%)"]
        },
        tree: {:add, {:money, :EUR, 100}, {:percent, 20}}
      },
      %{
        name: :tax_on_amount,
        means: "a tax put on an amount",
        slots: [],
        said: %{
          en: ["20% VAT on €100"],
          de: ["20 % MwSt auf 100 €"],
          fr: ["20 % de TVA sur 100 €"],
          it: ["20% [di] IVA su 100 €"],
          es: ["20 % [de] IVA sobre 100 €"],
          ja: {:not_said, "the amount comes first, `100ユーロ + 20%消費税`"}
        },
        tree: {:on, {:percent, 20}, {:money, :EUR, 100}}
      },
      %{
        name: :tax_in_price,
        means: "a price with the tax in it, which does not say what is wanted",
        slots: [],
        said: %{
          en: ["€120 including 20% VAT"],
          de: ["120 € inkl. 20 % MwSt"],
          fr: ["120 € TTC TVA 20 %"],
          it: ["120 € IVA inclusa 20%"],
          es: ["120 € IVA incluido 20 %"],
          ja: ["120ユーロ 税込 20%"]
        },
        tree: :refused
      },
      %{
        name: :loan_in_other_words,
        means: "what is paid back each month, in other words for it",
        slots: [],
        said: %{
          en: [
            "(instalment on|installment on|EMI on|repay|borrow) €200,000 at 3.5% over 25 years"
          ],
          de: ["(Monatsrate|Kreditrate|Ratenkredit) für 200.000 € zu 3,5 % über 25 Jahre"],
          fr: ["(emprunter|rembourser|annuité de) 200 000 € à 3,5 % sur 25 ans"],
          it: ["(mensilità|rata) di 200.000 € al 3,5% in 25 anni"],
          es: ["(mensualidad|letra) de 200.000 € al 3,5 % en 25 años"],
          ja: ["€200,000を3.5%で25年借りる"]
        },
        tree:
          {:finance, :repayment,
           %{
             principal: {:money, :EUR, 200_000},
             rate: {:percent, 3.5},
             years: {:number, 25},
             compounding: :annually
           }}
      },
      %{
        name: :stated_interest_rate,
        means: "a loan that says what its percentage is",
        slots: [],
        said: %{
          en: ["loan €200,000 interest (rate |)3.5% 25 years"],
          de: ["Kredit 200.000 € (Zinssatz|Zins) 3,5 % 25 Jahre"],
          fr: ["prêt 200 000 € (taux d'intérêt|intérêt) 3,5 % 25 ans"],
          it: ["prestito 200.000 € (tasso di interesse|interessi) 3,5% 25 anni"],
          es: ["préstamo 200.000 € (tipo de interés|interés) 3,5 % 25 años"],
          ja: ["ローン€200,000 金利3.5% 25年"]
        },
        tree:
          {:finance, :repayment,
           %{
             principal: {:money, :EUR, 200_000},
             rate: {:percent, 3.5},
             years: {:number, 25},
             compounding: :annually
           }}
      },
      %{
        name: :linked_tax_added,
        means: "an amount and a tax whose rate is said after its name",
        slots: [],
        said: %{
          en: ["€100 (+|plus) VAT (of|at) 20%"],
          de: ["100 € (+|plus|zzgl.) MwSt von 20 %"],
          fr: ["100 € (+|plus) TVA de 20 %"],
          it: ["100 € (+|più) IVA (del|al) 20%"],
          es: ["100 € (+|más) IVA del 20 %"],
          ja: ["100ユーロに(消費税20%|20%の消費税)[を足す]"]
        },
        tree: {:add, {:money, :EUR, 100}, {:percent, 20}}
      }
    ]
  end
end
