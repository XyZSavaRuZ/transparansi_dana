class RecordArchiver
  ALLOWED_MODELS = [
    Orphanage,
    DonationRequest,
    Donation
  ].freeze

  ARCHIVE_TYPES = %w[temporary permanent].freeze

  Result = Struct.new(:record, :error, keyword_init: true) do
    def success?
      error.nil?
    end
  end

  def self.call(record:, actor:, reason:, archive_type: nil)
    new(
      record: record,
      actor: actor,
      reason: reason,
      archive_type: archive_type
    ).call
  end

  def initialize(record:, actor:, reason:, archive_type: nil)
    @record = record
    @actor = actor
    @reason = reason.to_s.strip
    @archive_type = archive_type
  end

  def call
    return failure(:invalid_record) unless allowed_record?
    return failure(:unauthorized) unless @actor&.admin?
    return failure(:reason_required) if @reason.blank?
    return failure(:invalid_archive_type) unless valid_archive_type?

    @record.with_lock do
      return failure(:already_archived) if @record.deleted_at.present?

      if @record.is_a?(Orphanage) &&
         @archive_type == "permanent" &&
         @record.donation_requests.where(status: "pending").exists?
        return failure(:pending_requests_require_audit)
      end

      ActiveRecord::Base.transaction do
        attributes = {
          deleted_at: Time.current,
          deleted_by_id: @actor.id,
          deletion_reason: @reason
        }

        if @record.is_a?(Orphanage)
          attributes[:archive_type] = @archive_type
        end

        @record.update!(attributes)

        metadata = {
          record_type: @record.class.name,
          record_id: @record.id
        }

        if @record.is_a?(Orphanage)
          metadata[:archive_type] = @archive_type
        end

        AuditEvent.create!(
          auditable: @record,
          action: "archived",
          actor: @actor,
          reason: @reason,
          metadata: metadata
        )
      end
    end

    Result.new(record: @record, error: nil)

  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.error(
      "Record archival validation failed: #{e.class}"
    )
    failure(:validation_failed)

  rescue StandardError => e
    Rails.logger.error(
      "Record archival failed: #{e.class}"
    )
    failure(:internal_error)
  end

  private

  def allowed_record?
    ALLOWED_MODELS.any? do |model|
      @record.is_a?(model)
    end
  end

  def valid_archive_type?
    if @record.is_a?(Orphanage)
      ARCHIVE_TYPES.include?(@archive_type)
    else
      @archive_type.nil?
    end
  end

  def failure(error)
    Result.new(record: nil, error: error)
  end
end
