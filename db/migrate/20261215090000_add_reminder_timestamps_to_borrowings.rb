class AddReminderTimestampsToBorrowings < ActiveRecord::Migration[8.1]
  def change
    add_column :borrowings, :due_soon_reminded_at, :datetime
    add_column :borrowings, :due_today_reminded_at, :datetime
  end
end
