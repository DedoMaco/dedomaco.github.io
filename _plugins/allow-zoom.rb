# frozen_string_literal: true

# The theme forbids zooming on phones ("user-scalable=no" in its head.html).
# Take that out of every finished page, so that small text can be enlarged.
Jekyll::Hooks.register [:pages, :documents], :post_render do |doc|
  next unless doc.output_ext == '.html' && doc.output

  doc.output = doc.output.sub(/user-scalable=no[ ,]*/, '')
end
