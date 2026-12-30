class AddSingleDayToPartnerships < ActiveRecord::Migration[8.1]
  def change
    add_column :partnerships,
               :single_day,
               :boolean,
               null: false,
               default: false,
               comment: "Starts and ends on same date; duration is [date, date+1)"
  end
end
