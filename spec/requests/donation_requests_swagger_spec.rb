require 'swagger_helper'

RSpec.describe 'Donation Requests API', type: :request do
  path '/donation_requests' do
    post 'Membuat pengajuan donasi' do
      tags 'Donation Requests'
      consumes 'application/json'
      produces 'application/json'

      parameter name: :donation_request, in: :body, schema: {
        type: :object,
        properties: {
          donation_request: {
            type: :object,
            properties: {
              orphanage_id: { type: :integer, example: 1 },
              request_code: { type: :string, example: 'REQ-SWAGGER-001' },
              donor_name: { type: :string, example: 'Donatur Uji' },
              donor_email: { type: :string, example: 'donatur@example.test' },
              proposed_amount: { type: :number, example: 500000 }
            },
            required: %w[orphanage_id request_code donor_name proposed_amount]
          }
        },
        required: ['donation_request']
      }

      response '201', 'Pengajuan donasi berhasil dibuat' do
        schema '$ref' => '#/components/schemas/DonationRequestSuccess'
        let!(:orphanage) do
          Orphanage.create!(
            name: 'Panti Asuhan Uji Swagger',
            address: 'Jl. Pengujian Swagger No. 1'
          )
        end

        let!(:admin) do
          User.create!(
            orphanage: orphanage,
            name: 'Admin Uji Swagger',
            email: 'admin-swagger@example.test',
            password: 'TestPassword123!',
            role: 'admin'
          )
        end

        let(:donation_request) do
          {
            donation_request: {
              orphanage_id: orphanage.id,
              request_code: 'REQ-SWAGGER-001',
              donor_name: 'Donatur Uji',
              donor_email: 'donatur@example.test',
              proposed_amount: 500000
            }
          }
        end

        before do
          post '/login',
               params: {
                 email: admin.email,
                 password: 'TestPassword123!'
               },
               as: :json
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body['status']).to eq('success')
          expect(body.dig('data', 'request_code')).to eq('REQ-SWAGGER-001')
          expect(body.dig('data', 'status')).to eq('pending')
        end
      end

      response '401', 'Pengguna belum terautentikasi' do
        schema '$ref' => '#/components/schemas/ErrorResponse'
        let(:donation_request) do
          {
            donation_request: {
              orphanage_id: 1,
              request_code: 'REQ-UNAUTH-001',
              donor_name: 'Donatur Uji',
              proposed_amount: 500000
            }
          }
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body['status']).to eq('error')
          expect(body.dig('error', 'code')).to eq('unauthorized')
        end
      end

      response '404', 'Panti asuhan tidak ditemukan' do
        schema '$ref' => '#/components/schemas/ErrorResponse'
        let!(:orphanage) do
          Orphanage.create!(
            name: 'Panti Asuhan Uji Swagger',
            address: 'Jl. Pengujian Swagger No. 1'
          )
        end

        let!(:admin) do
          User.create!(
            orphanage: orphanage,
            name: 'Admin Uji Swagger',
            email: 'admin-swagger@example.test',
            password: 'TestPassword123!',
            role: 'admin'
          )
        end

        let(:donation_request) do
          {
            donation_request: {
              orphanage_id: -999,
              request_code: 'REQ-NOTFOUND-001',
              donor_name: 'Donatur Uji',
              proposed_amount: 500000
            }
          }
        end

        before do
          post '/login',
               params: {
                 email: admin.email,
                 password: 'TestPassword123!'
               },
               as: :json
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body['status']).to eq('error')
          expect(body.dig('error', 'code')).to eq('not_found')
        end
      end

	      response '409', 'Kode pengajuan sudah digunakan' do
          schema '$ref' => '#/components/schemas/ErrorResponse'
        let!(:orphanage) do
          Orphanage.create!(
            name: 'Panti Asuhan Uji Swagger',
            address: 'Jl. Pengujian Swagger No. 1'
          )
        end

        let!(:admin) do
          User.create!(
            orphanage: orphanage,
            name: 'Admin Uji Swagger',
            email: 'admin-swagger@example.test',
            password: 'TestPassword123!',
            role: 'admin'
          )
        end

        let(:donation_request) do
          {
            donation_request: {
              orphanage_id: orphanage.id,
              request_code: 'REQ-DUPLICATE-001',
              donor_name: 'Donatur Kedua',
              proposed_amount: 750000
            }
          }
        end

        before do
          DonationRequest.create!(
            orphanage: orphanage,
            request_code: 'REQ-DUPLICATE-001',
            donor_name: 'Donatur Pertama',
            proposed_amount: 500000,
            status: 'pending'
          )

          post '/login',
               params: {
                 email: admin.email,
                 password: 'TestPassword123!'
               },
               as: :json
        end

        run_test! do |response|
          body = JSON.parse(response.body)

          expect(body['status']).to eq('error')
          expect(body.dig('error', 'code')).to eq('conflict')
        end
      end

	      response '422', 'Nama donatur tidak boleh kosong' do
        schema '$ref' => '#/components/schemas/ErrorResponse'
        let!(:orphanage) do
          Orphanage.create!(
            name: 'Panti Asuhan Uji Swagger',
            address: 'Jl. Pengujian Swagger No. 1'
          )
        end

        let!(:admin) do
          User.create!(
            orphanage: orphanage,
            name: 'Admin Uji Swagger',
            email: 'admin-swagger@example.test',
            password: 'TestPassword123!',
            role: 'admin'
          )
        end

        let(:donation_request) do
          {
            donation_request: {
              orphanage_id: orphanage.id,
              request_code: 'REQ-INVALID-NAME',
              donor_name: '',
              proposed_amount: 500000
            }
          }
        end

        before do
          post '/login',
               params: {
                 email: admin.email,
                 password: 'TestPassword123!'
               },
               as: :json
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body['status']).to eq('error')
          expect(body.dig('error', 'code')).to eq('validation_failed')
        end
      end

	      response '422', 'Jumlah donasi harus lebih besar dari nol' do
        schema '$ref' => '#/components/schemas/ErrorResponse'
        let!(:orphanage) do
          Orphanage.create!(
            name: 'Panti Asuhan Uji Swagger',
            address: 'Jl. Pengujian Swagger No. 1'
          )
        end

        let!(:admin) do
          User.create!(
            orphanage: orphanage,
            name: 'Admin Uji Swagger',
            email: 'admin-swagger@example.test',
            password: 'TestPassword123!',
            role: 'admin'
          )
        end

        let(:donation_request) do
          {
            donation_request: {
              orphanage_id: orphanage.id,
              request_code: 'REQ-INVALID-AMOUNT',
              donor_name: 'Donatur Uji',
              proposed_amount: 0
            }
          }
        end

        before do
          post '/login',
               params: {
                 email: admin.email,
                 password: 'TestPassword123!'
               },
               as: :json
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body['status']).to eq('error')
          expect(body.dig('error', 'code')).to eq('validation_failed')
        end
      end
    end
  end
end