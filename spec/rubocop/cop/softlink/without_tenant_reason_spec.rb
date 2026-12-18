# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::WithoutTenantReason, :config do
  def message_for(call)
    "`#{call}` needs a comment on the line above or at the end of the line " \
      "saying why tenant scoping is bypassed (at least 10 characters, not a placeholder)."
  end

  let(:message) { message_for("ActsAsTenant.without_tenant") }

  context "when acts_as_tenant is in the target Gemfile.lock" do
    let(:gem_versions) { { "acts_as_tenant" => "2.3.4" } }

    it "fires on a bare block call" do
      expect_offense(<<~RUBY)
        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "fires on the call without a block and on ::ActsAsTenant" do
      expect_offense(<<~RUBY)
        ::ActsAsTenant.without_tenant
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "accepts a comment on the line directly above" do
      expect_no_offenses(<<~RUBY)
        # Platform-wide report.
        ActsAsTenant.without_tenant { Account.count }
      RUBY
    end

    it "accepts a comment at the end of the same line" do
      expect_no_offenses(<<~RUBY)
        ActsAsTenant.without_tenant do # platform-wide report
          Account.count
        end
      RUBY
    end

    it "does not accept a comment two lines above" do
      expect_offense(<<~RUBY)
        # too far away

        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "does not accept a comment on the line below or inside the block" do
      expect_offense(<<~RUBY)
        ActsAsTenant.without_tenant do
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
          # inside
          Account.count
        end
      RUBY
    end

    it "does not accept the end-of-line comment of the previous statement" do
      expect_offense(<<~RUBY)
        x = 1 # explains x
        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "does not accept an empty comment" do
      expect_offense(<<~RUBY)
        #
        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "does not accept a placeholder or a too-short comment" do
      expect_offense(<<~RUBY)
        # TODO
        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
        # TODO: explain this later
        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
        ActsAsTenant.without_tenant { Account.count } # because
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
        ActsAsTenant.without_tenant { Account.count } # rubocop:disable Style/Foo
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "fires on ActsAsTenant.current_tenant = nil" do
      expect_offense(<<~RUBY)
        ActsAsTenant.current_tenant = nil
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message_for("ActsAsTenant.current_tenant = nil")}
      RUBY
    end

    it "fires on ActsAsTenant.with_tenant(nil)" do
      expect_offense(<<~RUBY)
        ActsAsTenant.with_tenant(nil) { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message_for("ActsAsTenant.with_tenant(nil)")}
      RUBY
    end

    it "accepts the other bypasses when a reason is given" do
      expect_no_offenses(<<~RUBY)
        # Cleanup job runs outside any request.
        ActsAsTenant.current_tenant = nil
        ActsAsTenant.with_tenant(nil) { Account.count } # platform-wide report
      RUBY
    end

    it "ignores setting or switching to a real tenant" do
      expect_no_offenses(<<~RUBY)
        ActsAsTenant.current_tenant = account
        ActsAsTenant.with_tenant(account) { Account.count }
      RUBY
    end

    it "ignores other receivers" do
      expect_no_offenses("Other.without_tenant { 1 }")
    end
  end

  context "when acts_as_tenant is absent from the target Gemfile.lock" do
    let(:gem_versions) { {} }

    it "does not run at all" do
      expect_no_offenses("ActsAsTenant.without_tenant { Account.count }")
    end
  end

  context "when running through the default configuration", :isolated_environment do
    include RubocopRunner

    before do
      write_project("app/models/report.rb" => "ActsAsTenant.without_tenant { 1 }\n")
    end

    it "is silent without acts_as_tenant in the project's lockfile" do
      expect(run_rubocop("Softlink/WithoutTenantReason")).to be_empty
    end

    it "fires once acts_as_tenant is in the project's lockfile" do
      write_lockfile("acts_as_tenant")

      expect(run_rubocop("Softlink/WithoutTenantReason").size).to eq(1)
    end
  end

  context "when there is no Gemfile.lock at all", :isolated_environment do
    include RubocopRunner

    before do
      RuboCop::Cop::Softlink::LockfileGated.warned.clear
      write_project("app/controllers/orders_controller.rb" => "x = 1\n", "app/models/order.rb" => "x = 1\n")
    end

    it "warns once on stderr that the cop was skipped" do
      run_rubocop("Softlink/WithoutTenantReason")

      expect(rubocop_stderr.scan("rubocop-softlink: Softlink/WithoutTenantReason was skipped").size).to eq(1)
    end

    it "names the gem that gates the cop" do
      run_rubocop("Softlink/WithoutTenantReason")

      expect(rubocop_stderr).to include("lists `acts_as_tenant`")
    end

    it "still reports no offences" do
      expect(run_rubocop("Softlink/WithoutTenantReason")).to be_empty
    end

    it "does not warn when the lockfile exists but lacks the gem" do
      write_lockfile("rails")
      run_rubocop("Softlink/WithoutTenantReason")

      expect(rubocop_stderr).not_to include("was skipped")
    end

    it "does not warn when the lockfile lists the gem" do
      write_lockfile("acts_as_tenant")
      run_rubocop("Softlink/WithoutTenantReason")

      expect(rubocop_stderr).not_to include("was skipped")
    end
  end
end
