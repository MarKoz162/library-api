class SendReturnRemindersJob < ApplicationJob
  queue_as :default

  def perform(today = Date.current)
    remind :due_soon, Borrowing.active.due_between(today + 1, today + Borrowing::REMINDER_DAYS_BEFORE_DUE)
    remind :due_today, Borrowing.active.due_between(today, today)
  end

  private

  def remind(reminder, borrowings)
    column = :"#{reminder}_reminded_at"

    borrowings.where(column => nil).each do |borrowing|
      Borrowing.transaction do
        claimed = Borrowing.active.where(id: borrowing.id, column => nil).update_all(column => Time.current) == 1
        ReturnReminderMailer.public_send(reminder, borrowing).deliver_later if claimed
      end
    end
  end
end
