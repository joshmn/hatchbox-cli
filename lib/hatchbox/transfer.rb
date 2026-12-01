# frozen_string_literal: true

module Hatchbox
  module Transfer
    POLL_SECONDS = 0.2

    module_function

    def follow(pid:, path:, step:, total: nil)
      loop do
        step.transfer(done: File.size?(path).to_i, total: total)
        break if Process.waitpid(pid, Process::WNOHANG)

        sleep(POLL_SECONDS)
      end
      step.transfer(done: File.size?(path).to_i, total: File.size?(path).to_i)
      Hatchbox.exit_code($?)
    rescue Interrupt
      stop(pid)
      raise
    end

    def stop(pid)
      Process.kill("TERM", pid)
      Process.wait(pid)
    rescue Errno::ESRCH, Errno::ECHILD
      nil
    end
  end
end
