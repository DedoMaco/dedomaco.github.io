# frozen_string_literal: true

# What search engines see. Nothing here changes the text on the pages.
module Seo
  ENOUGH = 70  # characters; a shorter description says too little
  LIMIT = 160  # Google shows about this much

  module_function

  # The author's own first sentences, whole, up to about LIMIT characters.
  def summary(text)
    text.split(/(?<=[.!?…])\s+/).reduce('') do |sum, sentence|
      longer = "#{sum} #{sentence}".strip
      break sum if sum.length >= ENOUGH && longer.length > LIMIT

      longer
    end
  end
end

# The description of a post is made from its excerpt, which is the whole first
# paragraph. The cards on the home page don't use the excerpt.
Jekyll::Hooks.register :posts, :pre_render, priority: :high do |post, _payload|
  post.data['excerpt'] = Seo.summary(RecipeData.plain(post.data['excerpt'].to_s.gsub(/\{:.*?\}/, '')))
end

# Tag pages are short lists that repeat the categories. Visitors keep them, but
# they stay out of the sitemap; _includes/metadata-hook.html adds "noindex".
Jekyll::Hooks.register :site, :pre_render do |site|
  site.pages.each { |page| page.data['sitemap'] = false if page.data['layout'] == 'tag' }
end
