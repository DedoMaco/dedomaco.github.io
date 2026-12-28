# frozen_string_literal: true

require 'json'

# Tells search engines that a post is a recipe (https://schema.org/Recipe).
# Everything comes from the post itself: the table under "ПРОДУКТИ" and the
# list under "ТЕХНОЛОГИЯ" (or "ПРИГОТВЯНЕ"). A post with several methods uses
# the first one. A post without both sections gets no recipe data.
module RecipeData
  INGREDIENTS = /\A\#{2,3}\s+\W*ПРОДУКТИ/
  STEPS = /\A\#{2,3}\s+\W*(ТЕХНОЛОГИЯ|ПРИГОТВЯНЕ)/
  HEADING = /\A\#{1,6}\s/

  module_function

  # The lines between the first heading that matches and the next heading.
  def section(markdown, heading)
    lines = markdown.lines.map(&:strip)
    start = lines.index { |line| line.match?(heading) }
    start ? lines.drop(start + 1).take_while { |line| !line.match?(HEADING) } : []
  end

  def plain(text)
    text.gsub(/!?\[([^\]]*)\]\([^)]*\)/, '\1').gsub(%r{<sup>o</sup>}, '°')
        .gsub(/<[^>]*>/, '').gsub(/\*+/, '').gsub(/\s+/, ' ').strip
  end

  def ingredients(markdown)
    rows = section(markdown, INGREDIENTS).select { |line| line.start_with?('|') }
    rows.drop(2).filter_map do |row| # drop the header and the |:---| line
      name, *amount = row.split('|').drop(1).map { |cell| plain(cell) }
      amount = amount.reject { |cell| cell.empty? || cell == '-' }
      [name, amount.join(' ')].reject(&:empty?).join(' - ') unless name.to_s.empty?
    end
  end

  def steps(markdown)
    section(markdown, STEPS).filter_map { |line| plain(line[2..]) if line.match?(/\A[-*] \S/) }
  end

  def build(post, site)
    ingredients = ingredients(post.content)
    steps = steps(post.content)
    return if ingredients.empty? || steps.empty?

    image = post.data['image']
    image = image['path'] if image.is_a?(Hash)
    base = "#{site.config['url']}#{site.config['baseurl']}"
    {
      '@context' => 'https://schema.org', '@type' => 'Recipe',
      'name' => post.data['title'],
      'image' => image && ["#{base}#{File.join(post.data['media_subpath'].to_s, image)}"],
      'author' => { '@type' => 'Person', 'name' => site.config.dig('social', 'name') },
      'datePublished' => post.date.iso8601,
      'description' => plain(post.data['excerpt'].to_s.gsub(/\{:.*?\}/, '')),
      'recipeCategory' => post.data['categories'].drop(1).join(', '),
      'keywords' => post.data['tags'].join(', '),
      'inLanguage' => site.config['lang'],
      'recipeIngredient' => ingredients,
      'recipeInstructions' => steps.map { |step| { '@type' => 'HowToStep', 'text' => step } }
    }.compact
  end
end

Jekyll::Hooks.register :posts, :pre_render do |post, _payload|
  data = RecipeData.build(post, post.site)
  # "</" would end the <script> element early; "<\/" means the same in JSON
  post.data['recipe_json'] = JSON.generate(data).gsub('</', '<\/') if data
end
