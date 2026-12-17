require 'minitest/autorun'
require 'mocha/minitest'
require 'stringio'
require 'tmpdir'
require_relative '../lib/providers/kunavo'

class TestKunavo < Minitest::Test
  def setup
    @provider = Providers::Kunavo.new(logger: ColoredLogger.new(StringIO.new))
    @price = { 'unit' => 'per_1m_tokens', 'input' => 1.25, 'output' => 5,
               'cache_read' => 0.1, 'cache_write' => nil }
    @row = { 'endpoint' => 'chat', 'id' => 'test-model', 'name' => 'Test Model', 'vendor' => 'Example',
             'context_window' => 4000, 'max_output_tokens' => 1000,
             'capabilities' => %w[vision function thinking], 'pricing' => @price }
    @data = { 'currency' => 'USD', 'models' => [@row, { 'endpoint' => 'image' }] }
  end

  def test_public_feed
    client, response = mock, mock
    Net::HTTP.expects(:start).with('kunavo.com', 443, use_ssl: true,
                                   open_timeout: 5, read_timeout: 15).yields(client).returns(response)
    client.expects(:get).with('/pricing.json').returns(response)
    response.expects(:value)
    response.expects(:body).returns(JSON.generate(@data))
    assert_equal @data, @provider.send(:fetch_catalog)
  end

  def test_import_preserves_rates_and_skips_media
    @price['long_context'] = { 'above_input_tokens' => 2000, 'input' => 2.5, 'output' => 9,
                               'cache_read' => 0.2, 'cache_write' => 3 }
    models = @provider.send(:process_models, @data)
    assert_equal ['test-model'], models.map { |m| m['id'] }
    model = models.first
    assert_equal 'kunavo', model['provider']
    assert_equal 'example', model['family']
    assert_equal %w[text image], model.dig('modalities', 'input')
    assert_equal ['text'], model.dig('modalities', 'output')
    assert_equal %w[function_calling reasoning], model['capabilities']
    rates = model.dig('pricing', 'text_tokens')
    assert_equal({ 'input_per_million' => 1.25, 'output_per_million' => 5,
                   'cache_read_per_million' => 0.1 }, rates['standard'])
    assert_equal({ 'above_input_tokens' => 2000, 'input_per_million' => 2.5,
                   'output_per_million' => 9, 'cache_read_per_million' => 0.2,
                   'cache_write_per_million' => 3 }, rates['long_context'])
  end

  def test_invalid_or_empty_feed_preserves_previous_file
    Dir.mktmpdir do |dir|
      Dir.chdir(dir) do
        @row['capabilities'] = []
        @provider.stubs(:fetch_catalog).returns(@data)
        @provider.run
        previous = File.read(Providers::Kunavo::TARGET)
        assert_equal ['text'], JSON.parse(previous).dig('modalities', 'input')
        [
          @data.merge('models' => []), @data.merge('models' => [@row, @row]),
          @data.merge('currency' => 'EUR'), @data.merge('models' => [@row.merge('name' => '<b>')]),
          @data.merge('models' => [@row.merge('pricing' => @price.merge('unit' => 'per_call'))]),
          @data.merge('models' => [@row.merge('pricing' => @price.merge('input' => nil))]),
          @data.merge('models' => [@row.merge('pricing' => @price.merge('output' => -1))])
        ].each do |invalid|
          @provider.stubs(:fetch_catalog).returns(invalid)
          @provider.run
          assert_equal previous, File.read(Providers::Kunavo::TARGET)
        end
      end
    end
  end

  def test_valid_api_subset
    path = File.expand_path('../catalog/kunavo/openapi.yaml', __dir__)
    valid, errors = OpenAPI::Validator.validate(path)
    assert valid, errors.inspect
    spec = YAML.safe_load_file(path)
    refute_nil OpenAPIParser.parse(spec, strict_reference_validation: true)
    assert_equal %w[/chat/completions /models], spec.fetch('paths').keys.sort
  end
end
