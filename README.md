# Summary

Hamstore is a light-weight Ruby library to temporarily store CI/CD pipeline metadata. As a pipeline executes, unique instance parameters are created
that relate to the pipeline execution; for example a ? or a ?.
Passing the parameters between jobs or temporarily storing the pipeline instance metadata in a text file can be cumbersome and complicated.
Hamstore utilizes two AWS services (Amazon DynamoDB and AWS Key Management Service) to provide an easy way to securely store and retrieve the
pipeline metadata.

Hamstore keeps all the values in a DynamoDB table. Hamstore follows the Amazon best practice of "always encrypt data at rest".
All values are encrypted using KMS, so you can safely secure sensitive data.  All of the Hamstore Ruby methods or CLI commands require specifying
the table name and the KMS key used for encryption.
Most of the time you'll probably just be looking up single values, but functionality is provided to dump the entire table so it can be easily viewed.

# Prerequisites

## AWS CloudFormation
TODO:

## AWS DynamoDB Table

Hamstore uses AWS DynamoDB tables to store keys and values.  Refer to the development section below for configuration details.

Refer to the [AWS DynamoDB developer documentation](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Introduction.html) for technical details.

# Usage

**cli**

Shell scripts are the most common building blocks of pipeline jobs, so using the CLI is probably the easiest way to store and retrieve values.
You can use the following commands to manipulate your data store:

    $ hamstore.rb store --table <table-name> --identifier <pipeline-name> --keyname <key> --value <value> --kmsid <kms-key-id>
    $ hamstore.rb retrieve --table <table-name> --identifier <pipeline-name> --keyname <key>

**api**

If your pipeline scripts happen to be written in Ruby, Hamstore API method calls can be used (for a bit more flexibility?):

    hamstore = Hamstore.new(table_name: <table-name>, key_id: <ksm-key-id>)
    hamstore.store(<pipeline-name>, <key>, <value>)
    value = hamstore.retrieve(<pipeline-name>, <key>)
    values_hash = hamstore.retrieve_all(<pipeline-name>)

# Development

To test and validate the Hamstore library, Rspec tests are provided.

* First, a KMS key is required. Since KMS keys cost money and cannot be deleted after creation, it is recommended
to [create a KMS key from the AWS console](https://console.aws.amazon.com/iam/home?encryptionKeys/#encryptionKeys/us-east-1).

Refer to the [AWS KMS documentation](https://docs.aws.amazon.com/kms/latest/developerguide/create-keys.html) for technical details.

* After the KMS key is created, create a new stack that contains a DynamoDB table that will store the pipeline metadata.

Edit the simple CloudFormation template (./config/dynamo.json) using the KMS key and setting a new DynamoDB table name.
Then create the new stack by setting a <stack-name> on the command line:

    $ aws cloudformation create-stack --stack-name <stack-name> --template-body file://config/dynamo.json

* Run the Rspec tests.

Set a shell variable to the name of the DynamoDB table (again use the <stack-name> on the command line). Then run Rspec.

    $ export table_name=`aws cloudformation describe-stacks --stack-name <stack-name> --query Stacks[*].Outputs[*].OutputValue --output text`
    $ rspec

* Run the Cucumber tests; note that the table_name shell variable is used, as set above.

    $ source .env
    $ bundle exec cucumber

# Comparison to Hamburgerstore

- removes all references to hamburgers
- not a drop-in replacement for Hamburgerstore; DynamoDB tables must be recreated (due to Ruby hardcoded table key "hamdata")
- replaces older aws-sdk-core, aws-sdk-resources, aws-sdk-ec2 with aws-sdk-dynamodb and aws-sdk-kms

# Feedback

If you have any feedback/request/bug reports, feel free to open a GitHub issue. Alternatively, you can send email.

* jscodefix at sheffel.org

# License

MIT License

Copyright (c) 2025 Expert Services LLC

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
