require 'aws-sdk-kms'
require 'aws-sdk-dynamodb'
require 'base64'

# data store for pipeline instance metadata
class Hamstore
  def initialize(options = {})
    check_kms(options)
    check_dynamo(options)

    raise 'need to specify table_name parameter' if options[:table_name].nil?

    @table = @ddb.table(options[:table_name])
    raise "failed to get DynamoDB table: #{options[:table_name]}" if @table.nil?  # TODO: passes with invalid table name
  end

  def encrypt(value)
    value = ' ' if value.empty?
    encrypted_value = @kms.encrypt(key_id: @kms_key_id, plaintext: value).ciphertext_blob
    Base64.encode64(encrypted_value)
  end

  def decrypt(value)
    raise HamKeyNotFoundInItemError, 'The key' if value.nil?

    encrypted_value = Base64.decode64(value)
    @kms.decrypt(ciphertext_blob: encrypted_value).plaintext.strip
  end

  def check_kms(options)
    # raise 'need to specify kms_key_id parameter' if options[:kms_key_id].nil?
    @kms_key_id = options[:key_id]
    if options[:kms].nil?
      raise 'need to specify region' if options[:region].nil?

      @kms = Aws::KMS::Client.new region: options[:region]
    else
      @kms = options[:kms]
    end
  end

  def check_dynamo(options)
    if options[:dynamo].nil?
      raise 'need to specify region' if options[:region].nil?

      @ddb = Aws::DynamoDB::Resource.new region: options[:region]
    else
      @ddb = options[:dynamo]
    end
  end

  def store(identifier, key, value)
    raise 'need to specify kms key_id parameter' if @kms_key_id.nil? # TODO: why?

    item = @table.get_item(key: { 'hamdata' => identifier }).item
    item = { 'hamdata' => identifier } if item.nil?
    item[key] = encrypt(value)
    @table.put_item(item: item, return_values: :ALL_OLD)
  end

  def ddb_get_item(identifier)
    item = @table.get_item(key: { 'hamdata' => identifier }).item
    raise HamNoItemInTableError, "No values for '#{identifier}' found in table." if item.nil?

    item
  end

  def retrieve(identifier, key)
    error = nil
    begin
      item = ddb_get_item(identifier)
    rescue StandardError => e
      error = e
    end
    raise HamKeyNotFoundInItemError, "The key '#{key}' was not found in '#{identifier}' hamstore." if !error.nil? || item.nil? || item[key].nil?

    decrypt(item[key])
  end

  def retrieve_all(identifier)
    encrypted_items = ddb_get_item(identifier)
    hamstore = encrypted_items.delete('hamdata')
    result = { 'hamdata' => hamstore }
    encrypted_items.each_pair do |key, value|
      result[key] = decrypt(value)
    end
    result
  end
end

class HamException < StandardError
end

class HamNoItemInTableError < HamException
end

class HamKeyNotFoundInItemError < HamException
end

# store a set of parameters (?)
