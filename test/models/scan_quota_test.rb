require "test_helper"

class ScanQuotaTest < ActiveSupport::TestCase
  test "allows scans up to the daily limit, then refuses" do
    quota = ScanQuota.new("owner-1", per_owner: 2, global: 100)
    2.times { quota.reserve! }
    error = assert_raises(ScanQuota::LimitReached) { quota.reserve! }
    assert_includes error.message, "Daily limit reached (2 scans)"
  end

  test "each owner has their own limit" do
    ScanQuota.new("owner-1", per_owner: 1, global: 100).reserve!
    assert_nothing_raised { ScanQuota.new("owner-2", per_owner: 1, global: 100).reserve! }
  end

  test "the whole app has a daily limit too" do
    ScanQuota.new("owner-1", per_owner: 5, global: 2).reserve!
    ScanQuota.new("owner-2", per_owner: 5, global: 2).reserve!
    assert_raises(ScanQuota::LimitReached) { ScanQuota.new("owner-3", per_owner: 5, global: 2).reserve! }
  end

  test "releasing a reservation gives the scan back" do
    quota = ScanQuota.new("owner-1", per_owner: 1, global: 100)
    reservation = quota.reserve!
    quota.release(reservation)
    assert_nothing_raised { quota.reserve! }
  end

  test "scans from yesterday do not count" do
    ScanLog.create!(owner_token: "owner-1", created_at: 2.days.ago)
    assert_nothing_raised { ScanQuota.new("owner-1", per_owner: 1, global: 100).reserve! }
  end
end
