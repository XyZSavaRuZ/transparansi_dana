class AddRoleCheckConstraintToUsers < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :users,
                         "role IN ('admin', 'staff')",
                         name: "users_role_valid"
  end
end
