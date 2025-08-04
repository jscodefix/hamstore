require 'aws-sdk-dynamodb'
require 'aws-sdk-kms'
require 'base64'
require 'English'
require 'hamstore'

timestamp = Time.now.strftime '%y%m%d%H%M%S'
key = "test_key_#{timestamp}"
value = "test_val_#{timestamp}"
hamstore_identifier = "test_id_#{timestamp}"

Given(/^test data to use$/) do
  @hamstore_identifier = hamstore_identifier
  @key = key
  @value = value
  @empty_value = ''
end

Given(/^a region to operate in$/) do
  @region = ENV['hamstore_aws_region']
  # @endpoint = ENV['endpoint']
  raise if @region.nil?
end

Given(/^a KMS key id to use$/) do
  @kms_key_id = ENV['hamstore_kms_key_id']
  raise if @kms_key_id.nil? || @kms_key_id.empty?

  @kms = Aws::KMS::Client.new region: @region
  resp = @kms.list_key_policies(key_id: @kms_key_id, limit: 1).policy_names
  expect(resp.size).to eq(1), "Did not find key with key ID '@kms_key_id'"
end

Given(/^a DynamoDB table to use$/) do
  @table_name = ENV['hamstore_table_name']
  raise if @table_name.nil?

  @ddb = Aws::DynamoDB::Resource.new region: @region
  @table = @ddb.table(@table_name)
end

When(/^I store a value in the keystore using the API$/) do
  hamstore = Hamstore.new(dynamo: @ddb, table_name: @table_name, key_id: @kms_key_id, kms: @kms)
  hamstore.store(@hamstore_identifier, @key, @value)
end

When(/^I store an empty value in the keystore using the API$/) do
  hamstore = Hamstore.new(dynamo: @ddb, table_name: @table_name, key_id: @kms_key_id, kms: @kms)
  hamstore.store(@hamstore_identifier, @key, @empty_value)
end

Then(/^I should see that encrypted data in the raw data store$/) do
  item = @table.get_item(key: { 'hamdata' => @hamstore_identifier }).item
  # we can't encrypt and get the same encrypted value, so just assert it exists and isn't the plaintext
  expect(item[@key]).to be
  expect(item[@key]).not_to eq @value
end

When(/^I retrieve a value from the keystore using the API$/) do
  hamstore = Hamstore.new(dynamo: @ddb, table_name: @table_name, key_id: @kms_key_id, kms: @kms)
  hamstore.store(@hamstore_identifier, @key, @value)
  @result = hamstore.retrieve(@hamstore_identifier, @key)
end

When(/^I retrieve an empty value from the keystore using the API$/) do
  hamstore = Hamstore.new(dynamo: @ddb, table_name: @table_name, key_id: @kms_key_id, kms: @kms)
  hamstore.store(@hamstore_identifier, @key, @empty_value)
  @result = hamstore.retrieve(@hamstore_identifier, @key)
end

Then(/^I should get that data back in plaintext$/) do
  expect(@result).to eq @value
end

Then(/^I should get that data back as an empty string$/) do
  expect(@result).to eq @empty_value
end

When(/^I retrieve all values from the data store using the API$/) do
  hamstore = Hamstore.new(dynamo: @ddb, table_name: @table_name, key_id: @kms_key_id, kms: @kms)
  hamstore.store("#{@hamstore_identifier}_retrieveall", "#{@key}1", "#{@value}1")
  hamstore.store("#{@hamstore_identifier}_retrieveall", "#{@key}2", "#{@value}2")
  hamstore.store("#{@hamstore_identifier}_retrieveall", "#{@key}3", "#{@value}3")
  @result = hamstore.retrieve_all("#{@hamstore_identifier}_retrieveall")
end

Then(/^I should get back a hash of all the values$/) do
  expect(@result.size).to eq 4
  expect(@result["#{@key}1"]).to eq "#{@value}1"
  expect(@result["#{@key}2"]).to eq "#{@value}2"
  expect(@result["#{@key}3"]).to eq "#{@value}3"
end

When(/^I store a value in the keystore using the CLI$/) do
  @key = "#{@key}-cli"
  command = "bin/hamstore.rb store \
    --table #{@table_name} \
    --keyname #{@key} \
    --identifier #{@hamstore_identifier} \
    --kmsid #{@kms_key_id} \
    --value #{@value}-cli"
  `#{command}`
end

When(/^I store an empty value in the keystore using the CLI$/) do
  @key = "#{@key}-cli"
  escaped_value = '"' + @empty_value + '"'
  command = "bin/hamstore.rb store \
    --table #{@table_name} \
    --keyname #{@key} \
    --identifier #{@hamstore_identifier} \
    --kmsid #{@kms_key_id} \
    --value #{escaped_value}"
  `#{command}`
end

When(/^I retrieve a value from the keystore using the CLI$/) do
  @value = "#{@value}-cli"
  command = "bin/hamstore.rb store \
    --table #{@table_name} \
    --keyname #{@key} \
    --identifier #{@hamstore_identifier} \
    --kmsid #{@kms_key_id} \
    --value #{@value}"
  `#{command}`
  command = "bin/hamstore.rb retrieve \
    --table #{@table_name} \
    --keyname #{@key} \
    --identifier #{@hamstore_identifier}"
  raw_result = `#{command}`
  @result = raw_result.strip
end

When(/^I retrieve an empty value from the keystore using the CLI$/) do
  escaped_value = '"' + @empty_value + '"'
  command = "bin/hamstore.rb store \
    --table #{@table_name} \
    --keyname #{@key} \
    --identifier #{@hamstore_identifier} \
    --kmsid #{@kms_key_id} \
    --value #{escaped_value}"
  `#{command}`
  command = "bin/hamstore.rb retrieve \
    --table #{@table_name} \
    --keyname #{@key} \
    --identifier #{@hamstore_identifier}"
  raw_result = `#{command}`
  @result = raw_result.strip
end

Then(/^I should get an "([^"]*)" error that tells me that the value does not exist$/) do |exception_name|
  expect(@error.class.name).to be
  expect(@error.class.name).to eq exception_name
end

When(/^I try to retrieve a value for a non\-existent parameter name from the API$/) do
  begin
    hamstore = Hamstore.new(dynamo: @ddb, table_name: @table_name, key_id: @kms_key_id, kms: @kms)
    @result = hamstore.retrieve(@hamstore_identifier, "thiskeydoesnotexist-#{rand 1_000_000}")
    raise('Expected an exception to be thrown')
  rescue HamException => error
    @error = error
  end
end

When(/^I try to retrieve a value for a non\-existent Hamstore ID from the API$/) do
  begin
    hamstore = Hamstore.new(dynamo: @ddb, table_name: @table_name, key_id: @kms_key_id, kms: @kms)
    @result = hamstore.retrieve('bogusIdentifier', @key)
    raise('Expected an exception to be thrown')
  rescue HamException => error
    @error = error
  end
end

Then(/^I should receive a nil value$/) do
  pending # Write code here that turns the phrase above into concrete actions
end

When(/^I try to retrieve a value for a non\-existent parameter name from the CLI$/) do
  @key = "thiskeydoesnotexist-#{rand 1_000_000}"
  `bin/hamstore.rb retrieve --table #{@table_name} --keyname #{@key} --identifier #{@hamstore_identifier}`
  @exit_code = $CHILD_STATUS.exitstatus
end

Then(/^I should receive an empty string$/) do
  pending # Write code here that turns the phrase above into concrete actions
end

When(/^I try to retrieve a value from a store that does not exist$/) do
  pending # Write code here that turns the phrase above into concrete actions
end

Then(/^I should get an error that tells me that the store does not exist\.$/) do
  pending # Write code here that turns the phrase above into concrete actions
end

When(/^I try to retrieve a value for a non\-existent Hamstore ID from the CLI$/) do
  @hamstore_identifier = "thiskeydoesnotexist-#{rand 1_000_000}"
  `bin/hamstore.rb retrieve --table #{@table_name} --keyname #{@key} --identifier #{@hamstore_identifier}`
  @exit_code = $CHILD_STATUS.exitstatus
end

When(/^I receive an exception from a store CLI call$/) do
  `hamstore.rb store --table BogusTable --keyname BogusKey --identifier BogusIdentifier --kmsid BogusKey --value BogusValue`
  @exit_code = $CHILD_STATUS.exitstatus
end

When(/^I receive an exception from a retrieve CLI call$/) do
  `bin/hamstore.rb retrieve --table BogusTable --keyname BogusKey --identifier BogusIdentifier`
  @exit_code = $CHILD_STATUS.exitstatus
end

Then(/^I should get non-zero exit code$/) do
  raise 'Should have received a non-zero exit code' if @exit_code == 0
end

Then(/^I should get an error in the command output that tells me that the value does not exist$/) do
  # pending # Write code here that turns the phrase above into concrete actions
end

# When(/^I retrieve all values from the data store using the CLI$/) do
#   pending # Write code here that turns the phrase above into concrete actions
# end

# Then(/^I should get back a JSON document of all the values$/) do
#   pending # Write code here that turns the phrase above into concrete actions
# end

# When(/^I try to retrieve a value using the wrong KMS key$/) do
#   pending # Write code here that turns the phrase above into concrete actions
# end

# Then(/^I should get an error that tells me I was using the wrong key\.$/) do
#   pending # Write code here that turns the phrase above into concrete actions
# end
