defmodule MehrSchulferienWeb.VacationHelpers do
  @moduledoc """
  Shared helpers for the vacation pages.

  The vacation template directory is compiled by both
  `MehrSchulferienWeb.VacationView` and `MehrSchulferienWeb.VacationHTML`;
  both import this module so each helper exists exactly once.
  """

  alias MehrSchulferien.Calendars.DateHelpers
  alias MehrSchulferienWeb.Formatters.DateFormatter

  @doc """
  Returns planning tips for each vacation type
  """
  def vacation_planning_tip("sommerferien") do
    "Die Sommerferien sind die längsten Ferien des Jahres. Beliebte Reiseziele sind früh ausgebucht - planen Sie rechtzeitig!"
  end

  def vacation_planning_tip("osterferien") do
    "Osterferien eignen sich ideal für Städtereisen oder erste Wanderungen. Beachten Sie die variablen Osterfeiertage!"
  end

  def vacation_planning_tip("herbstferien") do
    "Herbstferien bieten sich für Wanderurlaub oder Städtereisen an. Die Nebensaison bietet oft günstigere Preise."
  end

  def vacation_planning_tip("weihnachtsferien") do
    "Weihnachtsferien umfassen Weihnachten und Silvester. Familienbesuche und Winterurlaub früh planen!"
  end

  def vacation_planning_tip("winterferien") do
    "Winterferien sind ideal für Skiurlaub. In manchen Bundesländern gibt es keine Winterferien."
  end

  def vacation_planning_tip("pfingstferien") do
    "Pfingstferien dauern meist nur wenige Tage. Perfekt für Kurzurlaube oder verlängerte Wochenenden."
  end

  def vacation_planning_tip(_) do
    "Nutzen Sie die Ferienzeit für gemeinsame Aktivitäten mit der Familie."
  end

  @doc """
  Returns the months to display for a vacation period as `{year, month}`
  tuples. Carrying the year keeps a vacation across New Year from rendering
  its January in the year it started.
  """
  def get_relevant_months(%{starts_on: starts_on, ends_on: ends_on}) do
    months = DateHelpers.months_in_range(starts_on, ends_on)

    if starts_on.year != ends_on.year do
      # Vacation spans year boundary (e.g., Christmas vacation)
      months
    else
      # Add one month before and after if reasonable
      months_with_context =
        if starts_on.month > 1,
          do: [{starts_on.year, starts_on.month - 1} | months],
          else: months

      months_with_context =
        if ends_on.month < 12 and length(months_with_context) < 3,
          do: months_with_context ++ [{ends_on.year, ends_on.month + 1}],
          else: months_with_context

      # Limit to max 3 months for better layout
      Enum.take(months_with_context, 3)
    end
  end

  def get_relevant_months(_), do: []

  @doc """
  A number of days as it is said: "1 Tag", "5 Tage".
  """
  def days_text(1), do: "1 Tag"
  def days_text(days), do: "#{days} Tage"

  @doc """
  What is left of a running vacation, as the end of a sentence about it:
  "laufen noch 3 Tage!", and "enden heute." on its last day.
  """
  def remaining_text(period, today) do
    case Date.diff(period.ends_on, today) do
      0 -> "enden heute."
      days -> "laufen noch #{days_text(days)}!"
    end
  end

  # On the last day "enden heute." already names the date.
  defp end_date_text(%{ends_on: today}, today), do: ""

  defp end_date_text(period, _today),
    do: " Bis #{DateFormatter.format_date_full(period.ends_on)}."

  @doc """
  Generates dynamic meta description based on vacation proximity
  """
  def dynamic_vacation_description(vacation_name, year, state_name, vacation_period, today) do
    if vacation_period do
      date_range =
        "#{DateFormatter.format_date_short(vacation_period.starts_on)}-#{DateFormatter.format_date_full(vacation_period.ends_on)}"

      duration = Date.diff(vacation_period.ends_on, vacation_period.starts_on) + 1

      cond do
        # Vacation is ongoing
        Date.compare(today, vacation_period.starts_on) != :lt &&
            Date.compare(today, vacation_period.ends_on) != :gt ->
          "🎉 #{vacation_name} #{year} in #{state_name} #{remaining_text(vacation_period, today)}#{end_date_text(vacation_period, today)} Alle Ferientermine mit Kalender & iCal-Export."

        # Vacation is upcoming within 30 days
        Date.diff(vacation_period.starts_on, today) in 1..30 ->
          days_until = Date.diff(vacation_period.starts_on, today)

          "⏰ Nur noch #{days_text(days_until)} bis zu den #{vacation_name}! #{state_name} #{year}: #{date_range} (#{duration} Tage). Jetzt Urlaub planen!"

        # Vacation is upcoming within 60 days
        Date.diff(vacation_period.starts_on, today) in 31..60 ->
          days_until = Date.diff(vacation_period.starts_on, today)

          "📅 #{vacation_name} #{year} in #{state_name} beginnen in #{days_until} Tagen: #{date_range}. Frühbucher sparen! Plus alle Ferientermine #{year}."

        # Vacation just ended (within 7 days)
        Date.diff(today, vacation_period.ends_on) in 1..7 ->
          "#{vacation_name} #{year} in #{state_name} sind vorbei. Nächste Ferien planen: Alle kommenden Ferientermine mit Kalender & iCal-Export."

        # Default description
        true ->
          "#{vacation_name} #{year} in #{state_name}: #{date_range} (#{duration} Tage). Kalenderansicht, iCal-Export, Reiseplanung und alle anderen Ferientermine #{year}."
      end
    else
      year_int = if is_binary(year), do: String.to_integer(year), else: year

      if year_int > today.year do
        "#{vacation_name} #{year} in #{state_name} - Termine werden etwa 12-18 Monate im Voraus veröffentlicht. Aktuelle Schulferien, Kalender und Urlaubsplanung für #{state_name}."
      else
        "#{vacation_name} #{year} Termine für #{state_name} werden in Kürze veröffentlicht. Alle Schulferien #{state_name} mit Kalender, iCal-Export und Reisetipps."
      end
    end
  end
end
