module ApplicationHelper
  DECK_COLORS = [
    { main: "#2f6bff", soft: "#dfe9ff" },
    { main: "#7a4dff", soft: "#ebe4ff" },
    { main: "#00a38c", soft: "#d6f3ee" },
    { main: "#d6338a", soft: "#fbe0ef" },
    { main: "#e8890c", soft: "#ffecd0" },
    { main: "#3f9d3f", soft: "#e0f3dd" }
  ].freeze

  def deck_style(deck)
    color = DECK_COLORS[deck.id % DECK_COLORS.size]
    "--deck: #{color[:main]}; --deck-soft: #{color[:soft]}"
  end

  ICONS = {
    camera: '<path d="M14.5 4h-5L7 7H4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2h-3l-2.5-3z"/><circle cx="12" cy="13" r="3"/>',
    arrow_left: '<path d="m12 19-7-7 7-7"/><path d="M19 12H5"/>',
    layers: '<path d="M12.83 2.18a2 2 0 0 0-1.66 0L2.6 6.08a1 1 0 0 0 0 1.83l8.58 3.91a2 2 0 0 0 1.66 0l8.58-3.9a1 1 0 0 0 0-1.83Z"/><path d="m22 17.65-9.17 4.16a2 2 0 0 1-1.66 0L2 17.65"/><path d="m22 12.65-9.17 4.16a2 2 0 0 1-1.66 0L2 12.65"/>',
    target: '<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2"/>',
    plus: '<path d="M5 12h14"/><path d="M12 5v14"/>',
    file_check: '<path d="M15 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7Z"/><path d="M14 2v4a2 2 0 0 0 2 2h4"/><path d="m9 15 2 2 4-4"/>'
  }.freeze

  def icon(name)
    tag.svg(ICONS.fetch(name).html_safe, class: "icon", viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
                                         "stroke-width": 2, "stroke-linecap": "round", "stroke-linejoin": "round", aria: { hidden: true })
  end

  def quiz_option_class(item, index)
    classes = [ "option" ]
    if item["result"]
      classes << "right" if index == item["answer_index"]
      classes << "wrong" if item["picked"] == index && index != item["answer_index"]
    end
    classes.join(" ")
  end

  def quiz_kind_label(item)
    label = { "mc" => "Choose the answer", "tf" => "True or false?", "write" => "Type the answer" }.fetch(item["kind"])
    item["retry"] ? "Second try: #{label}" : label
  end
end
