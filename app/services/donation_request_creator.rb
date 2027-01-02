class DonationRequestCreator
  Result = Struct.new(:donation_request, :error, keyword_init: true) do
    def success?
      error.nil?
    end
  end

  def self.call(params, request_id: nil)
    new(params, request_id: request_id).call
  end

  def initialize(params, request_id: nil)
    @params = params
    @request_id = request_id
  end

  def call
    orphanage = Orphanage.find_by(id: @params[:orphanage_id], deleted_at: nil)

    return failure(:not_found) unless orphanage

    if DonationRequest.exists?(request_code: @params[:request_code])
      return failure(:conflict)
    end

    donation_request = orphanage.donation_requests.new(
      @params.except(:orphanage_id)
    )

    ActiveRecord::Base.transaction do
      donation_request.save!

      DonationRequestEvent.create!(
        donation_request: donation_request,
        event_type: "created",
        description: "Pengajuan donasi berhasil dibuat."
      )
    end

    Rails.logger.info(
      {
        event: "donation_request_created",
        request_id: @request_id,
        donation_request_id: donation_request.id
      }.to_json
    )

    Result.new(donation_request: donation_request, error: nil)

  rescue ActiveRecord::RecordNotUnique
    failure(:conflict)

  rescue ActiveRecord::RecordInvalid => e
    record = e.record

    if record.is_a?(DonationRequest)
      if record.errors.details[:request_code].any? do |detail|
           detail[:error] == :taken
         end
        failure(:conflict)
      else
        Result.new(
          donation_request: record,
          error: :validation_failed
        )
      end
    else
      Rails.logger.error(
        "DonationRequest event creation failed: #{e.class}"
      )
      failure(:internal_error)
    end

  rescue StandardError => e
    Rails.logger.error(
      "DonationRequest creation failed: #{e.class}"
    )
    failure(:internal_error)
  end

  private

  def failure(error)
    Result.new(donation_request: nil, error: error)
  end
end