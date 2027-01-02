require "rails_helper"

RSpec.describe RecordRestorer, type: :service do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Pengujian Pemulihan",
      address: "Jl. Pengujian No. 30"
    )
  end

  let!(:admin) do
    User.create!(
      name: "Admin Pemulihan",
      email: "admin-pemulihan@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let!(:staff) do
    User.create!(
      name: "Staff Pemulihan",
      email: "staff-pemulihan@example.test",
      password: "TestPassword123!",
      role: "staff"
    )
  end

  let(:archive_reason) { "Panti ditutup sementara." }
  let(:restore_reason) { "Panti kembali beroperasi." }

  before do
    orphanage.update_columns(
      deleted_at: 1.day.ago,
      deleted_by_id: admin.id,
      deletion_reason: archive_reason,
      archive_type: "temporary"
    )
  end

  describe ".call" do
    it "restores an archived record and records a new audit event" do
      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: restore_reason
      )

      expect(result).to be_success

      orphanage.reload
      expect(orphanage.deleted_at).to be_nil
      expect(orphanage.deleted_by_id).to be_nil
      expect(orphanage.deletion_reason).to be_nil
      expect(orphanage.archive_type).to be_nil

      event = AuditEvent.last
      expect(event.auditable).to eq(orphanage)
      expect(event.action).to eq("restored")
      expect(event.actor).to eq(admin)
      expect(event.reason).to eq(restore_reason)
      expect(event.metadata["previous_archive_type"]).to eq("temporary")
    end

    it "rejects restoration of a permanently archived orphanage" do
      orphanage.update_columns(archive_type: "permanent")

      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: restore_reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:permanent_archive)

      orphanage.reload
      expect(orphanage.deleted_at).to be_present
      expect(orphanage.archive_type).to eq("permanent")
      expect(AuditEvent.count).to eq(0)
    end

    it "rejects restoration of an archived donation and preserves its archival audit event" do
      donation = Donation.create!(
        orphanage: orphanage,
        donation_code: "DON-RESTORE-001",
        donor_name: "Donatur Pemulihan",
        amount: 100_000,
        donation_date: Date.current,
        payment_method: "transfer"
      )

      RecordArchiver.call(
        record: donation,
        actor: admin,
        reason: archive_reason
      )

      result = described_class.call(
        record: donation,
        actor: admin,
        reason: restore_reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:invalid_record)
      expect(donation.reload.deleted_at).to be_present
      expect(
        AuditEvent.where(auditable: donation).pluck(:action)
      ).to eq(["archived"])
    end

    it "rejects restoration of an archived donation request" do
      request = DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-RESTORE-001",
        donor_name: "Donatur Pemulihan",
        proposed_amount: 100_000,
        status: "pending"
      )

      RecordArchiver.call(
        record: request,
        actor: admin,
        reason: archive_reason
      )

      result = described_class.call(
        record: request,
        actor: admin,
        reason: restore_reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:invalid_record)
      expect(request.reload.deleted_at).to be_present
      expect(
        AuditEvent.where(auditable: request).pluck(:action)
      ).to eq(["archived"])
    end

    it "rejects a staff actor" do
      result = described_class.call(
        record: orphanage,
        actor: staff,
        reason: restore_reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:unauthorized)
      expect(orphanage.reload.deleted_at).to be_present
      expect(AuditEvent.count).to eq(0)
    end

    it "requires a reason" do
      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: "   "
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:reason_required)
      expect(orphanage.reload.deleted_at).to be_present
    end

    it "rejects an unsupported record type" do
      result = described_class.call(
        record: admin,
        actor: admin,
        reason: restore_reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:invalid_record)
    end

    it "rejects a record that is not archived" do
      orphanage.update_columns(
        deleted_at: nil,
        deleted_by_id: nil,
        deletion_reason: nil,
        archive_type: nil
      )

      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: restore_reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:not_archived)
      expect(AuditEvent.count).to eq(0)
    end

    it "rolls back restoration when audit creation fails" do
      allow(AuditEvent).to receive(:create!).and_raise(
        RuntimeError, "Simulated audit failure"
      )

      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: restore_reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:internal_error)

      orphanage.reload
      expect(orphanage.deleted_at).to be_present
      expect(orphanage.deleted_by_id).to eq(admin.id)
      expect(orphanage.deletion_reason).to eq(archive_reason)
      expect(orphanage.archive_type).to eq("temporary")
      expect(AuditEvent.count).to eq(0)
    end
  end
end
