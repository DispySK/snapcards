class CreateScanLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :scan_logs do |t|
      t.string :owner_token, null: false
      t.timestamps
    end
    add_index :scan_logs, %i[owner_token created_at]
    add_index :scan_logs, :created_at
  end
end
