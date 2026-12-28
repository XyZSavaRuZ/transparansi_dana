class AuditEvent < ApplicationRecord
  ACTIONS = %w[archived restored].freeze

  belongs_to :auditable, polymorphic: true
  belongs_to :actor, class_name: "User"

  before_validation :capture_actor_identity, on: :create

  validates :action, presence: true, inclusion: { in: ACTIONS }
  validates :actor_name, presence: true
  validates :actor_email, presence: true
  validates :reason, presence: true

  validate :actor_must_be_admin

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  private

  def capture_actor_identity
    return unless actor

    self.actor_name = actor.name
    self.actor_email = actor.email
  end

  def actor_must_be_admin
    return if actor&.admin?

    errors.add(:actor, "must be an admin")
  end

  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord,
      "Audit events are immutable and cannot be modified or deleted."
  end
end
