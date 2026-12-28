# This migration comes from solid_objects (originally 20260806000000)
# rbs_inline: enabled

class AddStateRevisionToSolidObjectsInstances < ActiveRecord::Migration[7.1]
  # @rbs () -> void
  def change
    add_column SolidObjects.table_name(:instances),
      :state_revision,
      :bigint,
      null: false,
      default: 0
  end
end
