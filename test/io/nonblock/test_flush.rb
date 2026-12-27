# frozen_string_literal: false
require 'test/unit'
require 'timeout'
require 'fcntl'
begin
  require 'io/nonblock'
rescue LoadError
end

class TestIONonblock < Test::Unit::TestCase
  def test_flush
    IO.pipe {|r, w|
      return if flush_test(r, w)
    }
    require 'socket';
    Socket.pair(:INET, :STREAM) {|s1, s2|
      return if flush_test(s1, s2)
    }
    omit "nonblocking IO did not work"
  end

  def flush_test(r, w)
    begin
      w.nonblock = true
    rescue Errno::EBADF
      return false
    end
    w.sync = false
    w << "b"
    w.flush
    w << "a" * 4096
    result = ""
    Timeout.timeout(10) {
      t0 = Thread.new {
        Thread.pass
        w.close
      }
      t = Thread.new {
        while (Thread.pass; s = r.read(4096))
          result << s
        end
      }
      begin
        w.flush # assert_raise(IOError, "[ruby-dev:24985]") {w.flush}
      rescue Errno::EBADF, IOError
        # ignore [ruby-dev:35638]
      end
      assert_nothing_raised {t.join}
      t0.join
    }
    assert_equal(4097, result.size)
    true
  end

  def test_nonblock
    IO.pipe {|r, w|
      w.nonblock = false
      assert_equal(false, w.nonblock?)
      w.nonblock do
        assert_equal(true, w.nonblock?)
        w.nonblock(false) do
          assert_equal(false, w.nonblock?)
          w.nonblock(false) do
            assert_equal(false, w.nonblock?)
          end
          assert_equal(false, w.nonblock?)
        end
        assert_equal(true, w.nonblock?)
      end
      assert_equal(false, w.nonblock?)
    }
  rescue NotImplementedError
  end

  def test_nonblock_block_closed_keeps_append_flag_of_reused_descriptor
    assert_closed_in_block_keeps_append_flag(true)
  end

  def test_nonblock_false_block_closed_keeps_append_flag_of_reused_descriptor
    assert_closed_in_block_keeps_append_flag(false)
  end

  def assert_closed_in_block_keeps_append_flag(nb)
    omit_unless_restore_is_this_extension
    IO.pipe {|r, w|
      w.nonblock = !nb
      fd = w.fileno
      other = nil
      begin
        assert_nothing_raised {
          w.nonblock(nb) {
            w.close
            other = File.open(IO::NULL, "a")
          }
        }
        omit "descriptor #{fd} was not reused" unless other.fileno == fd
        assert_not_equal(0, other.fcntl(Fcntl::F_GETFL) & Fcntl::O_APPEND)
      ensure
        other&.close
      end
    }
  end

  def test_nonblock_block_closed_keeps_exception
    assert_closed_in_block_keeps_exception(true)
  end

  def test_nonblock_false_block_closed_keeps_exception
    assert_closed_in_block_keeps_exception(false)
  end

  def assert_closed_in_block_keeps_exception(nb)
    omit_unless_restore_is_this_extension
    IO.pipe {|r, w|
      w.nonblock = !nb
      e = assert_raise(RuntimeError) {
        w.nonblock(nb) {
          w.close
          raise "from the block"
        }
      }
      assert_equal("from the block", e.message)
    }
  end

  def test_nonblock_block_keeps_append_flag
    assert_block_keeps_append_flag(true)
  end

  def test_nonblock_false_block_keeps_append_flag
    assert_block_keeps_append_flag(false)
  end

  def assert_block_keeps_append_flag(nb)
    omit_unless_restore_is_this_extension
    File.open(IO::NULL, "w") {|f|
      f.nonblock = !nb
      f.nonblock(nb) {
        f.fcntl(Fcntl::F_SETFL, f.fcntl(Fcntl::F_GETFL) | Fcntl::O_APPEND)
        assert_not_equal(0, f.fcntl(Fcntl::F_GETFL) & Fcntl::O_APPEND)
      }
      assert_equal(!nb, f.nonblock?)
      assert_not_equal(0, f.fcntl(Fcntl::F_GETFL) & Fcntl::O_APPEND)
    }
  end

  # Skips the calling test unless IO#nonblock comes from this C extension,
  # built with F_GETFL: the only build whose restore keeps other flags.
  def omit_unless_restore_is_this_extension
    unless RUBY_ENGINE == "ruby"
      omit "IO#nonblock is not provided by this C extension"
    end
    omit "F_GETFL is not available" unless Fcntl.const_defined?(:F_GETFL)
  end
end if IO.method_defined?(:nonblock)
