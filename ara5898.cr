# ARA 5898 · Guide · Observing Nights
# Crystal core for the local-first trilingual night sky agent.
# The web interface in index.html mirrors this logic in the browser;
# this module is the tested, language-primary implementation.
# Identifiers derive only from the agent number, never from labels.
module Ara5898
  VERSION = "1.0.0"
  NUMBER  = 5898
  THEME   = {"en" => "Observing Nights", "pt" => "Noites de Observação", "es" => "Noches de Observación"}
  ROLE    = {"en" => "Guide", "pt" => "Guia", "es" => "Guía"}
  FUNC    = {"en" => "Etiquette guide for astronomer meetups", "pt" => "Guia de etiqueta em encontro de astrônomos", "es" => "Guía de etiqueta en encuentros de astrónomos"}
  EMOJI   = "🔦"
  IDEAS   = [
      {"en" => "Etiquette guide for astronomer meetups", "pt" => "Guia de etiqueta em encontro de astrônomos", "es" => "Guía de etiqueta en encuentros de astrónomos"},
      {"en" => "Observing Nights: start with the naked eye before any gear", "pt" => "Noites de Observação: comece a olho nu antes de qualquer equipamento", "es" => "Noches de Observación: empieza a simple vista antes que con equipos"},
      {"en" => "Pack a red flashlight, warm clothes and your checklist", "pt" => "Separe lanterna vermelha, roupa quente e sua checklist", "es" => "Prepara linterna roja, ropa abrigada y tu lista"},
      {"en" => "Log what you saw and review the session afterwards", "pt" => "Registre o que viu e revise a sessão depois", "es" => "Registra lo que viste y revisa la sesión después"}
  ]
  LABELS = {
    "en" => {"total" => "Total", "checked" => "checked", "records" => "Records", "moments" => "Moments"},
    "pt" => {"total" => "Total", "checked" => "conferidos", "records" => "Registros", "moments" => "Momentos"},
    "es" => {"total" => "Total", "checked" => "conferidos", "records" => "Registros", "moments" => "Momentos"},
  }
  SAFETY = {
    "en" => "Never look directly at the Sun; solar viewing only with a certified solar filter.",
    "pt" => "Nunca olhe direto para o Sol; observação solar apenas com filtro solar certificado.",
    "es" => "Nunca mires directo al Sol; observación solar solo con filtro solar certificado.",
  }

  struct Task
    getter title : String
    property done : Bool
    def initialize(@title : String, @done : Bool = false); end
  end

  struct Record
    getter name : String
    getter group : Int32
    property checked : Bool
    def initialize(@name : String, @group : Int32 = 1, @checked : Bool = false); end
  end

  struct Moment
    getter time : String
    getter note : String
    def initialize(@time : String, @note : String); end
  end

  # --- Session bookkeeping (mirrored by index.html) ---------------------
  def self.countdown_days(today : Time, target : Time) : Int32
    ((target - today).total_days).ceil.to_i
  end

  def self.budget_total(amounts : Array(Float64)) : Float64
    amounts.sum.round(2)
  end

  def self.tasks_done(tasks : Array(Task)) : Int32
    tasks.count(&.done)
  end

  def self.checked_count(records : Array(Record)) : Int32
    records.count(&.checked)
  end

  def self.records_in_group(records : Array(Record), group : Int32) : Array(Record)
    records.select { |rec| rec.group == group }
  end

  def self.sorted_moments(moments : Array(Moment)) : Array(Moment)
    moments.sort_by(&.time)
  end

  def self.search_ideas(query : String, lang : String = "en") : Array(String)
    q = query.downcase
    IDEAS.compact_map { |idea| idea[lang] if idea[lang].downcase.includes?(q) }
  end

  def self.summary(lang : String = "en") : String
    "ARA #{NUMBER} · #{ROLE[lang]} · #{THEME[lang]} #{EMOJI}"
  end

  def self.progress(done : Int32, total : Int32) : Float64
    return 0.0 if total <= 0
    (done.to_f / total * 100).round(1)
  end

  def self.retrospective(moments : Array(Moment), lang : String = "en") : String
    sorted = sorted_moments(moments)
    return summary(lang) if sorted.empty?
    "#{summary(lang)} · #{sorted.size} #{LABELS[lang]["moments"]} · #{sorted.first.time} → #{sorted.last.time}"
  end

  # --- Night-sky calculations (educational approximations) -------------
  SYNODIC_MONTH = 29.530588853 # days between new moons

  # Illuminated fraction of the Moon, 0-100, from its age in days.
  def self.moon_illumination(age_days : Float64) : Float64
    phase = (age_days % SYNODIC_MONTH) / SYNODIC_MONTH
    ((1.0 - Math.cos(2.0 * Math::PI * phase)) / 2.0 * 100).round(1)
  end

  # Telescope magnification from focal lengths in millimetres.
  def self.magnification(scope_focal_mm : Float64, eyepiece_mm : Float64) : Float64
    return 0.0 if eyepiece_mm <= 0
    (scope_focal_mm / eyepiece_mm).round(1)
  end

  # Exit pupil in millimetres for an aperture and magnification.
  def self.exit_pupil(aperture_mm : Float64, magnification : Float64) : Float64
    return 0.0 if magnification <= 0
    (aperture_mm / magnification).round(2)
  end

  # Rule of 500: longest untracked exposure in seconds before star
  # trails become noticeable, for a lens focal length in millimetres.
  def self.exposure_seconds(focal_mm : Float64) : Float64
    return 0.0 if focal_mm <= 0
    (500.0 / focal_mm).round(1)
  end

  # Shadow length for a vertical object and the Sun altitude in degrees.
  # Read the shadow on the ground; never look at the Sun itself.
  def self.shadow_length(height : Float64, sun_altitude_deg : Float64) : Float64
    return 0.0 if sun_altitude_deg <= 0 || sun_altitude_deg >= 90
    (height / Math.tan(sun_altitude_deg * Math::PI / 180.0)).round(2)
  end

  # Simple latitude estimate from a star culminating south of the zenith:
  # latitude = declination + (90 - altitude), all in degrees.
  def self.latitude_estimate(altitude_deg : Float64, declination_deg : Float64) : Float64
    (declination_deg + (90.0 - altitude_deg)).round(2)
  end

  # Bortle scale label (1 darkest .. 9 inner city), trilingual.
  def self.bortle_label(level : Int32, lang : String = "en") : String
    labels = {
      "en" => ["excellent dark sky", "typical dark sky", "rural sky", "rural/suburban transition",
               "suburban sky", "bright suburban sky", "suburban/urban transition", "city sky", "inner-city sky"],
      "pt" => ["céu escuro excelente", "céu escuro típico", "céu rural", "transição rural/suburbana",
               "céu suburbano", "céu suburbano brilhante", "transição suburbana/urbana", "céu de cidade", "céu de centro urbano"],
      "es" => ["cielo oscuro excelente", "cielo oscuro típico", "cielo rural", "transición rural/suburbana",
               "cielo suburbano", "cielo suburbano brillante", "transición suburbana/urbana", "cielo de ciudad", "cielo de centro urbano"],
    }
    list = labels[lang]? || labels["en"]
    list[(level.clamp(1, 9)) - 1]
  end

  # Expected meteors in a watch of given hours at a given hourly rate,
  # discounted by cloud cover fraction (0.0 clear .. 1.0 overcast).
  def self.expected_meteors(hours : Float64, hourly_rate : Float64, cloud_fraction : Float64) : Float64
    clear = (1.0 - cloud_fraction.clamp(0.0, 1.0))
    (hours * hourly_rate * clear).round(1)
  end

  # --- Trilingual playbook, notes and FAQ --------------------------------
  PLAYBOOK = {
    "en" => ["Check the Moon phase and weather before going out", "Pick targets for the date, place and hemisphere",
             "Pack a red flashlight, warm clothes and water", "Let your eyes adapt to the dark for 20 minutes",
             "Start with the naked eye, then binoculars, then telescope", "Log time, place, sky quality and what you saw",
             "Review the session and plan the next clear night"],
    "pt" => ["Confira a fase da Lua e o tempo antes de sair", "Escolha alvos para a data, o lugar e o hemisfério",
             "Separe lanterna vermelha, roupa quente e água", "Deixe os olhos se adaptarem ao escuro por 20 minutos",
             "Comece a olho nu, depois binóculos, depois telescópio", "Registre hora, lugar, qualidade do céu e o que viu",
             "Revise a sessão e planeje a próxima noite limpa"],
    "es" => ["Revisa la fase de la Luna y el clima antes de salir", "Elige objetivos para la fecha, el lugar y el hemisferio",
             "Prepara linterna roja, ropa abrigada y agua", "Deja que tus ojos se adapten a la oscuridad por 20 minutos",
             "Empieza a simple vista, luego binoculares, luego telescopio", "Registra hora, lugar, calidad del cielo y lo que viste",
             "Revisa la sesión y planifica la próxima noche despejada"],
  }
  SKY_NOTES = {
    "en" => ["A darker sky beats a bigger telescope", "The Moon washes out faint deep-sky objects",
             "Red light preserves night vision", "Dew ends sessions: bring a cloth and caps",
             "Averted vision reveals faint nebulae", "Sketching trains the eye more than photos",
             "Check forecasts, but verify with your own eyes", "Never point optics at the Sun without a certified filter"],
    "pt" => ["Céu mais escuro vence telescópio maior", "A Lua apaga objetos fracos de céu profundo",
             "Luz vermelha preserva a visão noturna", "Orvalho encerra sessões: leve pano e tampas",
             "Visão desviada revela nebulosas fracas", "Desenhar treina o olho mais que fotos",
             "Confira previsões, mas confirme com os próprios olhos", "Nunca aponte óptica para o Sol sem filtro certificado"],
    "es" => ["Un cielo más oscuro vence a un telescopio mayor", "La Luna borra objetos débiles de cielo profundo",
             "La luz roja preserva la visión nocturna", "El rocío termina sesiones: lleva paño y tapas",
             "La visión desviada revela nebulosas débiles", "Dibujar entrena el ojo más que las fotos",
             "Revisa pronósticos, pero confirma con tus propios ojos", "Nunca apuntes óptica al Sol sin filtro certificado"],
  }
  FAQ = {
    "en" => ["Keep observing data on the device only", "Start with binoculars before buying a telescope",
             "Plan around the Moon phase", "Dress warmer than you think", "Log every session, even the cloudy ones"],
    "pt" => ["Mantenha dados de observação só no aparelho", "Comece com binóculos antes de comprar telescópio",
             "Planeje em torno da fase da Lua", "Vista-se mais quente do que imagina", "Registre toda sessão, até as nubladas"],
    "es" => ["Mantén datos de observación solo en el dispositivo", "Empieza con binoculares antes de comprar telescopio",
             "Planifica según la fase de la Luna", "Abrígate más de lo que crees", "Registra cada sesión, incluso las nubladas"],
  }

  def self.playbook(lang : String = "en") : Array(String)
    PLAYBOOK[lang]? || PLAYBOOK["en"]
  end

  def self.sky_notes(lang : String = "en") : Array(String)
    SKY_NOTES[lang]? || SKY_NOTES["en"]
  end

  def self.faq(lang : String = "en") : Array(String)
    FAQ[lang]? || FAQ["en"]
  end


  def self.safety_note(lang : String = "en") : String
    SAFETY[lang]? || SAFETY["en"]
  end

  def self.privacy_note(lang : String = "en") : String
    case lang
    when "pt" then "Dados apenas no aparelho; sem contas e sem rastreamento. #{safety_note(lang)}"
    when "es" then "Datos solo en el dispositivo; sin cuentas y sin rastreo. #{safety_note(lang)}"
    else           "Data stays on the device; no accounts, no tracking. #{safety_note(lang)}"
    end
  end
end
