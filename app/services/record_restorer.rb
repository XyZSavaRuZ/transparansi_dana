class RecordRestorer
  ALLOWED_MODELS = [
    Orphanage,
    DonationRequest,
    Donation
  ].freeze

  Result = Struct.new(:record, :error, keyword_init: true) do
    def success?
      error.nil?
    end
  end

  def self.call(record:, actor:, reason:)
    new(record: record, actor: actor, reason: reason).call
  end

  def initialize(record:, actor:, reason:)
    @record = record
    @actor = actor
    @reason = reason.to_s.strip
  end

  def call
    return failure(:invalid_record) unless allowed_record?
    return failure(:unauthorized) unless @actor&.admin?
    return failure(:reason_required) if @reason.blank?

    @record.with_lock do
      return failure(:not_archived) if @record.deleted_at.nil?

      if @record.is_a?(Orphanage) &&
         @record.archive_type == "permanent"
        return failure(:permanent_archive)
      end

      ActiveRecord::Base.transaction do
        previous_archive_type = @record.archive_type if @record.is_a?(Orphanage)

        attributes = {
          deleted_at: nil,
          deleted_by_id: nil,
          deletion_reason: nil
        }

        attributes[:archive_type] = nil if @record.is_a?(Orphanage)

        @record.update!(attributes)

        metadata = {
          record_type: @record.class.name,
          record_id: @record.id
        }

        if @record.is_a?(Orphanage)
          metadata[:previous_archive_type] = previous_archive_type
        end

        AuditEvent.create!(
          auditable: @record,
          action: "restored",
          actor: @actor,
          reason: @reason,
          metadata: metadata
        )
      end
    end

    Result.new(record: @record, error: nil)

  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.error(
      "Record restoration validation failed: #{e.class}"
    )
    failure(:validation_failed)

  rescue StandardError => e
    Rails.logger.error(
      "Record restoration failed: #{e.class}"
    )
    failure(:internal_error)
  end

  private

  def allowed_record?
    ALLOWED_MODELS.any? do |model|
      @record.is_a?(model)
    end
  end

  def failure(error)
    Result.new(record: nil, error: error)
  end
end
