# frozen_string_literal: true

class CreateTestResults < ActiveRecord::Migration[8.0]
  def change
    create_table :test_results do |t|
      t.string :student_name, null: false
      t.string :subject, null: false
      t.decimal :marks, precision: 10, scale: 2, null: false
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :test_results, [ :subject, :occurred_at ]
  end
end
