"""production ready schema

Revision ID: 001_production_ready
Revises: 536c81dbd0a6
Create Date: 2026-04-24 10:00:00.000000

Melanjutkan dari schema awal (dd7aac8a722c -> 536c81dbd0a6):
- ALTER tabel users & attendance yang sudah ada
- CREATE tabel baru: shifts, user_shifts, leave_requests
- Tambah indexes untuk performa
"""
from typing import Union
from alembic import op
import sqlalchemy as sa

revision: str = '001_production_ready'
down_revision: Union[str, None] = '536c81dbd0a6'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # ─────────────────────────────────────────────
    # 1. ALTER TABLE users
    # ─────────────────────────────────────────────
    op.alter_column(
        'users', 'role',
        existing_type=sa.String(20),
        type_=sa.Enum('admin', 'pegawai', 'magang', 'satpam', 'supir', 'office_boy', name='userrole'),
        existing_nullable=True,
        nullable=False,
        server_default='pegawai',
    )
    op.add_column('users', sa.Column(
        'is_active', sa.String(1), nullable=False, server_default='1'
    ))
    op.add_column('users', sa.Column(
        'updated_at', sa.TIMESTAMP(),
        server_default=sa.text('CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP'),
        nullable=True,
    ))
    op.alter_column('users', 'nama_lengkap',  existing_type=sa.String(100), nullable=False)
    op.alter_column('users', 'no_hp',         existing_type=sa.String(20),  nullable=False)
    op.alter_column('users', 'nik',           existing_type=sa.String(16),  nullable=False)
    op.alter_column('users', 'email',         existing_type=sa.String(100), nullable=False)
    op.alter_column('users', 'password_hash', existing_type=sa.String(255), nullable=False)

    # ─────────────────────────────────────────────
    # 2. CREATE TABLE shifts  (harus sebelum ALTER attendance)
    # ─────────────────────────────────────────────
    op.create_table(
        'shifts',
        sa.Column('id', sa.String(36), primary_key=True),
        sa.Column('nama', sa.String(50), nullable=False),
        sa.Column('kode', sa.String(20), nullable=False, unique=True),
        sa.Column('jam_mulai', sa.Time, nullable=False),
        sa.Column('jam_selesai', sa.Time, nullable=False),
        sa.Column('durasi_jam', sa.String(3), nullable=False, server_default='8'),
        sa.Column('created_at', sa.TIMESTAMP, server_default=sa.text('CURRENT_TIMESTAMP')),
    )

    # ─────────────────────────────────────────────
    # 3. ALTER TABLE attendance  (setelah shifts dibuat)
    # ─────────────────────────────────────────────
    op.alter_column(
        'attendance', 'status',
        existing_type=sa.String(20),
        type_=sa.Enum('hadir', 'terlambat', 'pulang_awal', 'tidak_hadir', name='attendancestatus'),
        existing_nullable=True,
        nullable=False,
        server_default='hadir',
    )
    op.add_column('attendance', sa.Column(
        'shift_id', sa.String(36), sa.ForeignKey('shifts.id'), nullable=True
    ))
    op.add_column('attendance', sa.Column(
        'keterangan', sa.String(255), nullable=True
    ))
    op.add_column('attendance', sa.Column(
        'updated_at', sa.TIMESTAMP(),
        server_default=sa.text('CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP'),
        nullable=True,
    ))

    # ─────────────────────────────────────────────
    # 4. CREATE TABLE user_shifts
    # ─────────────────────────────────────────────
    op.create_table(
        'user_shifts',
        sa.Column('id', sa.String(36), primary_key=True),
        sa.Column('user_id', sa.String(36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('shift_id', sa.String(36), sa.ForeignKey('shifts.id', ondelete='CASCADE'), nullable=False),
        sa.Column('tanggal', sa.Date, nullable=False),
        sa.Column('created_at', sa.TIMESTAMP, server_default=sa.text('CURRENT_TIMESTAMP')),
    )

    # ─────────────────────────────────────────────
    # 5. CREATE TABLE leave_requests
    # ─────────────────────────────────────────────
    op.create_table(
        'leave_requests',
        sa.Column('id', sa.String(36), primary_key=True),
        sa.Column('user_id', sa.String(36), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('jenis', sa.Enum('cuti', 'izin', 'sakit', 'dinas_luar_kota', name='leavetype'), nullable=False),
        sa.Column('tanggal_mulai', sa.Date, nullable=False),
        sa.Column('tanggal_selesai', sa.Date, nullable=False),
        sa.Column('alasan', sa.Text, nullable=False),
        sa.Column('lampiran_url', sa.String(255), nullable=True),
        sa.Column('status', sa.Enum('pending', 'disetujui', 'ditolak', name='leavestatus'), nullable=False, server_default='pending'),
        sa.Column('catatan_admin', sa.Text, nullable=True),
        sa.Column('approved_by', sa.String(36), sa.ForeignKey('users.id'), nullable=True),
        sa.Column('approved_at', sa.TIMESTAMP, nullable=True),
        sa.Column('created_at', sa.TIMESTAMP, server_default=sa.text('CURRENT_TIMESTAMP')),
        sa.Column('updated_at', sa.TIMESTAMP, server_default=sa.text('CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP')),
    )

    # ─────────────────────────────────────────────
    # 6. Indexes untuk performa
    # ─────────────────────────────────────────────
    op.create_index('idx_attendance_user_date',  'attendance',     ['user_id', 'check_in'])
    op.create_index('idx_user_shifts_user_date', 'user_shifts',    ['user_id', 'tanggal'])
    op.create_index('idx_leave_user_status',     'leave_requests', ['user_id', 'status'])


def downgrade() -> None:
    op.drop_index('idx_leave_user_status',     table_name='leave_requests')
    op.drop_index('idx_user_shifts_user_date', table_name='user_shifts')
    op.drop_index('idx_attendance_user_date',  table_name='attendance')

    op.drop_table('leave_requests')
    op.drop_table('user_shifts')

    # Kembalikan attendance
    op.drop_column('attendance', 'updated_at')
    op.drop_column('attendance', 'keterangan')
    op.drop_column('attendance', 'shift_id')
    op.alter_column(
        'attendance', 'status',
        existing_type=sa.Enum('hadir', 'terlambat', 'pulang_awal', 'tidak_hadir', name='attendancestatus'),
        type_=sa.String(20),
        nullable=True,
        server_default=None,
    )

    op.drop_table('shifts')

    # Kembalikan users
    op.drop_column('users', 'updated_at')
    op.drop_column('users', 'is_active')
    op.alter_column(
        'users', 'role',
        existing_type=sa.Enum('admin', 'pegawai', 'magang', 'satpam', 'supir', 'office_boy', name='userrole'),
        type_=sa.String(20),
        nullable=True,
        server_default='pegawai',
    )
