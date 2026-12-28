require "rails_helper"

RSpec.describe RecordArchiver, type: :service do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Pengujian Arsip",
      address: "Jl. Pengujian No. 20"
    )
  end

  let!(:admin) do
    User.create!(
      name: "Admin Arsip",
      email: "admin-arsip@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let!(:staff) do
    User.create!(
      name: "Staff Arsip",
      email: "staff-arsip@example.test",
      password: "TestPassword123!",
      role: "staff"
    )
  end

  let!(:donation_request) do
    DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-ARCHIVE-001",
      donor_name: "Donatur Pengujian",
      proposed_amount: 500_000,
      status: "pending"
    )
  end

  let!(:donation) do
    Donation.create!(
      orphanage: orphanage,
      donation_code: "DON-ARCHIVE-001",
      donor_name: "Donatur Pengujian",
      amount: 500_000,
      donation_date: Date.current,
      payment_method: "transfer"
    )
  end

  let(:reason) { "Pengarsipan untuk pengujian sistem." }

  describe ".call" do
    it "archives an orphanage and records its audit event" do
      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason,
        archive_type: "temporary"
      )

      expect(result).to be_success
      expect(orphanage.reload.deleted_at).to be_present
      expect(orphanage.deleted_by_id).to eq(admin.id)
      expect(orphanage.deletion_reason).to eq(reason)
      expect(orphanage.archive_type).to eq("temporary")

      event = AuditEvent.last
      expect(event.auditable).to eq(orphanage)
      expect(event.action).to eq("archived")
      expect(event.actor).to eq(admin)
      expect(event.reason).to eq(reason)
      expect(event.metadata["archive_type"]).to eq("temporary")
    end

    it "archives an orphanage permanently when no pending requests remain" do
      donation_request.update!(
        status: "rejected"
      )

      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason,
        archive_type: "permanent"
      )

      expect(result).to be_success
      expect(orphanage.reload.archive_type).to eq("permanent")
      expect(AuditEvent.last.metadata["archive_type"]).to eq("permanent")
    end

    it "rejects permanent archival when pending requests exist" do
      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason,
        archive_type: "permanent"
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:pending_requests_require_audit)
      expect(orphanage.reload.deleted_at).to be_nil
      expect(donation_request.reload.status).to eq("pending")
      expect(AuditEvent.count).to eq(0)
    end

    it "allows temporary archival when pending requests exist" do
      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason,
        archive_type: "temporary"
      )

      expect(result).to be_success
      expect(orphanage.reload.archive_type).to eq("temporary")
      expect(donation_request.reload.status).to eq("pending")
    end

    it "allows permanent archival after all pending requests are rejected" do
      donation_request.update!(
        status: "rejected"
      )

      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason,
        archive_type: "permanent"
      )

      expect(result).to be_success
      expect(orphanage.reload.archive_type).to eq("permanent")
      expect(donation_request.reload.status).to eq("rejected")
    end

    it "rejects an orphanage without an archive type" do
      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:invalid_archive_type)
      expect(orphanage.reload.deleted_at).to be_nil
    end

    it "rejects an invalid orphanage archive type" do
      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason,
        archive_type: "unknown"
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:invalid_archive_type)
      expect(orphanage.reload.deleted_at).to be_nil
    end

    it "archives a donation request" do
      result = described_class.call(
        record: donation_request,
        actor: admin,
        reason: reason
      )

      expect(result).to be_success
      expect(donation_request.reload.deleted_at).to be_present
    end

    it "archives a donation" do
      result = described_class.call(
        record: donation,
        actor: admin,
        reason: reason
      )

      expect(result).to be_success
      expect(donation.reload.deleted_at).to be_present
    end

    it "rejects a staff actor" do
      result = described_class.call(
        record: orphanage,
        actor: staff,
        reason: reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:unauthorized)
      expect(orphanage.reload.deleted_at).to be_nil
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
      expect(orphanage.reload.deleted_at).to be_nil
    end

    it "rejects unsupported record types" do
      result = described_class.call(
        record: admin,
        actor: admin,
        reason: reason
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:invalid_record)
    end

    it "rejects an already archived record" do
      orphanage.update_columns(
        deleted_at: Time.current,
        deleted_by_id: admin.id,
        deletion_reason: reason,
        archive_type: "temporary"
      )

      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason,
        archive_type: "temporary"
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:already_archived)
      expect(AuditEvent.count).to eq(0)
    end

    it "rolls back archival when audit creation fails" do
      allow(AuditEvent).to receive(:create!).and_raise(
        RuntimeError, "Simulated audit failure"
      )

      result = described_class.call(
        record: orphanage,
        actor: admin,
        reason: reason,
        archive_type: "temporary"
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:internal_error)
      expect(orphanage.reload.deleted_at).to be_nil
      expect(orphanage.deleted_by_id).to be_nil
      expect(orphanage.deletion_reason).to be_nil
      expect(AuditEvent.count).to eq(0)
    end
  end
end
