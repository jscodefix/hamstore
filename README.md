# Summary

Hamstore is an easy, lightweight way to store data about your pipeline runs. As you go through your pipeline, you're going to produce a lot of information that's relevant to your pipeline instance, and having to store that in a text file or pass parameters between jobs can get very unwieldy very quickly. Hamstore utilizes two AWS services (Amazon DynamoDB and AWS Key Management Service) to provide an easy way to securely store the data your pipeline needs, without the bother of having to set it up yourself.

Hamstore keeps all the values in a DynamoDB table. Hamstore follows the Amazon best practice of "always encrypt data at rest"; all values are encrypted using KMS, so you can safely secure sensitive data.  All calls require specifying the data store name, and the KMS key to use to encrypt with. Most of the time you'll probably just be looking up single values, but functionality is provided to dump the entire data store so it can be viewed easily.

# Prerequisites

## AWS DynamoDB Table

Hamstore uses an AWS DynamoDB table to store keys and values.  Refer to the development section below for configuration details.

# Usage

**cli**

Shell scripts are the most common building blocks of pipeline jobs, so using the CLI is probably the easiest way to store and retrieve values. You can use the following commands to manipulate your data store:

    $ hamstore.rb store --table <table-name> --identifier <pipeline-name> --keyname <key> --value <value> --kmsid <kms-key-id>
    $ hamstore.rb retrieve --table <table-name> --identifier <pipeline-name> --keyname <key>

**api**

If your pipeline scripts happen to be written in Ruby, you can just call Hamstore APIs directly, and get a bit more flexibility:

    hamstore = Hamstore.new(table_name: <table-name>, key_id: <ksm-key-id>)
    hamstore.store(<pipeline-name>, <key>, <value>)
    value = hamstore.retrieve(<pipeline-name>, <key>)
    values_hash = hamstore.retrieve_all(<pipeline-name>)

# Development

If you want to develop new features or fix bugs in Hamstore, awesome! You'll probably want to know how to run the tests, though, so here's how:

* First, you'll need to set up a KMS key. Since KMS keys cost money and cannot be deleted after creation, you'll probably want to [do that part manually](https://console.aws.amazon.com/iam/home?encryptionKeys/#encryptionKeys/us-east-1).

Read the [AWS KMS documentation](https://docs.aws.amazon.com/kms/latest/developerguide/create-keys.html).

* After your KMS key is created, you'll want to create a DynamoDB table to store your values in. We've provided a simple CloudFormation template for that, which you can run with the following command:

    ```aws cloudformation create-stack --stack-name <stack-name> --template-body file://config/dynamo.json```

After which, you'll need to find the name of your DynamoDB table and store that value for later.

    export table_name=`aws cloudformation describe-stacks --stack-name <stack-name> --query Stacks[*].Outputs[*].OutputValue --output text`

    rspec
    bundle exec cucumber region=<aws-region> table_name="$table_name" key_id=<kms-key-id>  # TODO: command-line options not used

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
