class ScanLog < ApplicationRecord
  validates :owner_token, presence: true
end
