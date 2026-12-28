require "rails_helper"

RSpec.describe AuditEvent, type: :model do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Uji Audit",
      address: "Jl. Pengujian No. 10"
    )
  end

  let!(:admin) do
    User.create!(
      name: "Admin Audit",
      email: "admin-audit@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let!(:staff) do
    User.create!(
      name: "Staff Audit",
      email: "staff-audit@example.test",
      password: "TestPassword123!",
      role: "staff"
    )
  end

  let!(:donation) do
    Donation.create!(
      orphanage: orphanage,
      donation_code: "DON-AUDIT-001",
      donor_name: "Donatur Audit",
      amount: 500_000,
      donation_date: Date.current,
      payment_method: "transfer"
    )
  end

  let(:valid_attributes) do
    {
      auditable: donation,
      actor: admin,
      action: "archived",
      reason: "Data diarsipkan untuk pengujian"
    }
  end

  it "is valid when created by an admin" do
    audit_event = AuditEvent.new(valid_attributes)

    expect(audit_event).to be_valid
  end

  it "automatically captures the admin identity" do
    audit_event = AuditEvent.create!(
      valid_attributes.merge(
        actor_name: "Nama Palsu",
        actor_email: "palsu@example.test"
      )
    )

    expect(audit_event.actor_name).to eq(admin.name)
    expect(audit_event.actor_email).to eq(admin.email)
  end

  it "rejects a staff actor" do
    audit_event = AuditEvent.new(valid_attributes.merge(actor: staff))

    expect(audit_event).not_to be_valid
    expect(audit_event.errors[:actor]).to be_present
  end

  it "requires a reason" do
    audit_event = AuditEvent.new(valid_attributes.merge(reason: ""))

    expect(audit_event).not_to be_valid
    expect(audit_event.errors[:reason]).to be_present
  end

  it "rejects unsupported actions" do
    audit_event = AuditEvent.new(valid_attributes.merge(action: "deleted"))

    expect(audit_event).not_to be_valid
    expect(audit_event.errors[:action]).to be_present
  end

  it "prevents updates through Active Record" do
    audit_event = AuditEvent.create!(valid_attributes)

    expect {
      audit_event.update!(reason: "Alasan diubah")
    }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end

  it "prevents deletion through Active Record" do
    audit_event = AuditEvent.create!(valid_attributes)

    expect {
      audit_event.destroy!
    }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end

  it "prevents direct database updates through the PostgreSQL trigger" do
    audit_event = AuditEvent.create!(valid_attributes)

    expect {
      AuditEvent.transaction(requires_new: true) do
        AuditEvent.where(id: audit_event.id).update_all(
          reason: "Perubahan langsung"
        )
      end
    }.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "prevents direct database deletion through the PostgreSQL trigger" do
    audit_event = AuditEvent.create!(valid_attributes)

    expect {
      AuditEvent.transaction(requires_new: true) do
        AuditEvent.where(id: audit_event.id).delete_all
      end
    }.to raise_error(ActiveRecord::StatementInvalid)
  end
end
