# frozen_string_literal: true

require 'rails_helper'

RSpec.configure do |config|
  # Specify a root folder where Swagger JSON files are generated
  # NOTE: If you're using the rswag-api to serve API descriptions, you'll need
  # to ensure that it's configured to serve Swagger from the same folder
  config.openapi_root = Rails.root.join('swagger').to_s

  # Define one or more Swagger documents and provide global metadata for each one
  # When you run the 'rswag:specs:swaggerize' rake task, the complete Swagger will
  # be generated at the provided relative path under openapi_root
  # By default, the operations defined in spec files are added to the first
  # document below. You can override this behavior by adding a openapi_spec tag to the
  # the root example_group in your specs, e.g. describe '...', openapi_spec: 'v2/swagger.json'
  config.openapi_specs = {
    'v1/swagger.yaml' => {
      openapi: '3.0.1',
      info: {
      title: 'API Donasi Blockchain',
      description: 'Dokumentasi REST API untuk aplikasi transparansi pengelolaan dana donasi berbasis teknologi blockchain.',
      version: 'v1'
      },


      components: {
        schemas: {
          DonationRequestSuccess: {
            type: :object,
              required: %w[status data],
                properties: {
                  status: {
                  type: :string,
          enum: ['success']
        },
        data: {
          type: :object,
          required: %w[
            id
            request_code
            donor_name
            proposed_amount
            status
          ],
          properties: {
            id: { type: :integer },
            request_code: { type: :string },
            donor_name: { type: :string },
            proposed_amount: { type: :string, example: '500000.0' },
            status: {
              type: :string,
              enum: %w[pending confirmed rejected]
            }
          }
        }
      }
    },
    ErrorResponse: {
      type: :object,
      required: %w[status error],
      properties: {
        status: {
          type: :string,
          enum: ['error']
        },
        error: {
          type: :object,
          required: %w[code message],
          properties: {
            code: { type: :string },
            message: { type: :string },
            details: {
              type: :object,
              additionalProperties: true
            }
          }
        }
      }
    }
  }
},
      
      paths: {},
      servers: [
      {
        url: 'http://localhost:3000',
        description: 'Development Server'
      }
      ]
    }
  }

  # Specify the format of the output Swagger file when running 'rswag:specs:swaggerize'.
  # The openapi_specs configuration option has the filename including format in
  # the key, this may want to be changed to avoid putting yaml in json files.
  # Defaults to json. Accepts ':json' and ':yaml'.
  config.openapi_format = :yaml
end
