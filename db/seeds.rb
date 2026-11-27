orphanage = Orphanage.find_or_create_by!(
  name: "Panti Asuhan Kasih Bunda"
) do |p|
  p.address = "Medan, Sumatera Utara"
  p.phone = "081234567890"
  p.email = "kasihbunda@example.com"
  p.description = "Panti asuhan untuk pengujian sistem transparansi dana."
end

User.find_or_create_by!(
  email: "admin@kasihbunda.example"
) do |u|
  u.orphanage = orphanage
  u.name = "Administrator"
  u.password_digest = "seed_password_digest"
end

DonationRequest.find_or_create_by!(
  request_code: "SEED-DONATION-001"
) do |d|
  d.orphanage = orphanage
  d.donor_name = "Donatur Seed"
  d.proposed_amount = 150000
  d.status = "pending"
end

puts "Seed berhasil dijalankan."