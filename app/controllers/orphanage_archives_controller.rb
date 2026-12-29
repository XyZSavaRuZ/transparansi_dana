class OrphanageArchivesController < ApplicationController
  before_action :require_admin!
  before_action :set_orphanage, only: [:archive, :restore]

  def index
    @orphanages = Orphanage
      .where.not(deleted_at: nil)
      .order(deleted_at: :desc)
  end

  def archive
    result = RecordArchiver.call(
      record: @orphanage,
      actor: current_user,
      reason: params[:reason],
      archive_type: params[:archive_type]
    )

    if result.success?
      redirect_to orphanages_path,
                  notice: "Panti asuhan berhasil diarsipkan."
    else
      redirect_to orphanages_path,
                  alert: archive_error_message(result.error)
    end
  end

  def restore
    result = RecordRestorer.call(
      record: @orphanage,
      actor: current_user,
      reason: params[:reason]
    )

    if result.success?
      redirect_to orphanage_archives_path,
                  notice: "Panti asuhan berhasil dipulihkan."
    else
      redirect_to orphanage_archives_path,
                  alert: restore_error_message(result.error)
    end
  end

  private

  def require_admin!
    return if current_user&.admin?

    if current_user
      redirect_to dashboard_path,
                  alert: "Hanya admin yang dapat mengelola arsip panti."
    else
      redirect_to login_path,
                  alert: "Silakan login sebagai admin."
    end
  end

  def set_orphanage
    @orphanage = Orphanage.find(params[:id])
  end

  def archive_error_message(error)
    case error
    when :reason_required
      "Alasan pengarsipan wajib diisi."
    when :invalid_archive_type
      "Jenis pengarsipan tidak valid."
    when :already_archived
      "Panti sudah diarsipkan."
    when :pending_requests_require_audit
      "Tinjau dan selesaikan seluruh pengajuan pending sebelum arsip permanen."
    else
      "Pengarsipan gagal. Silakan periksa kembali."
    end
  end

  def restore_error_message(error)
    case error
    when :reason_required
      "Alasan pemulihan wajib diisi."
    when :not_archived
      "Panti tidak sedang diarsipkan."
    when :permanent_archive
      "Arsip permanen tidak dapat dipulihkan melalui mekanisme biasa."
    else
      "Pemulihan gagal. Silakan periksa kembali."
    end
  end
end
