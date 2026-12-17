require 'json'
require_relative 'base'

module Providers
  class Kunavo < Base
    # The two-operation OpenAPI 3.0 excerpt is maintained by hand.
    def can_pull_api_specs? = false
    def can_pull_model_info? = true
    def can_pull_pricing? = true

    # The authenticated model list also includes media. The public price
    # feed supplies the endpoint, limits and rates without an account.
    PRICING = URI('https://kunavo.com/pricing.json').freeze
    TARGET = 'input_sources/native/kunavo/models.jsonl'

    def run
      models = process_models(fetch_catalog)
      raise ArgumentError, 'No chat models in feed' if models.empty?
      raise ArgumentError, 'Duplicate model ID' if models.map { |m| m['id'] }.uniq.size != models.size

      dir = File.dirname(TARGET)
      FileUtils.mkdir_p(dir)
      Tempfile.create('models', dir) do |file|
        models.each { |model| file.puts JSON.generate(model) }
        file.close
        File.rename(file.path, TARGET)
      end
      @logger.info("Updated #{models.size} Kunavo chat models")
    rescue StandardError => e
      @logger.error("Skipping Kunavo update (#{e.class})")
    end

    private

    def fetch_catalog
      response = Net::HTTP.start(PRICING.host, PRICING.port, use_ssl: true,
                                  open_timeout: 5, read_timeout: 15) do |http|
        http.get(PRICING.request_uri)
      end
      response.value
      JSON.parse(response.body)
    end

    def process_models(data)
      raise ArgumentError unless data['currency'] == 'USD' && data['models'].is_a?(Array)

      data['models'].filter_map do |row|
        next unless row.fetch('endpoint') == 'chat'

        price = row.fetch('pricing')
        raise ArgumentError unless price.fetch('unit') == 'per_1m_tokens'

        id, name, vendor = row.values_at('id', 'name', 'vendor')
        # The registry embeds feed strings in HTML and Markdown.
        raise ArgumentError unless [id, name, vendor].all? do |s|
          s.is_a?(String) && s.match?(/\A[[:alnum:]][[:alnum:] ._:()\/+~-]*\z/)
        end
        raise ArgumentError unless row.values_at('context_window', 'max_output_tokens').all? { |n| n.is_a?(Integer) && n.positive? }

        flags = row.fetch('capabilities')
        raise ArgumentError unless flags.is_a?(Array)
        input = ['text']
        input << 'image' if flags.include?('vision')
        features = []
        features << 'function_calling' if flags.include?('function')
        features << 'reasoning' if flags.include?('thinking')
        tokens = { 'standard' => rates(price) }
        if (tier = price['long_context'])
          threshold = tier.fetch('above_input_tokens')
          raise ArgumentError unless threshold.is_a?(Integer) && threshold.positive?
          tokens['long_context'] = rates(tier).merge('above_input_tokens' => threshold)
        end
        {
          'id' => id, 'name' => name, 'provider' => 'kunavo', 'family' => vendor.downcase,
          'context_window' => row['context_window'], 'max_output_tokens' => row['max_output_tokens'],
          'modalities' => { 'input' => input, 'output' => ['text'] },
          'capabilities' => features, 'pricing' => { 'text_tokens' => tokens }
        }
      end.sort_by { |model| model['name'] }
    end

    def rates(price)
      # Cache reads and writes are separate input rates, not output tokens.
      %w[input output cache_read cache_write].each_with_object({}) do |key, result|
        value = price[key]
        next if key.start_with?('cache_') && value.nil?
        raise ArgumentError unless value.is_a?(Numeric) && value.finite? && value >= 0
        result["#{key}_per_million"] = value
      end
    end
  end
end
