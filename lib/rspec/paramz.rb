require "rspec/paramz/version"
require "prism"

module RSpec
  module Paramz
    module ExampleGroupMethods
      def paramz(*args, &block)
        unless block_given?
          raise ArgumentError, "No block given to paramz."
        end

        labels = args.first
        labels = labels.call if labels.respond_to?(:call)
        args[1..].each do |arg|
          location = arg.source_location
          source = spec_file_content(location.first)
          lambda_node = find_lambda_node(Prism.parse(source).value, location)
          raise ArgumentError, "Could not parse paramz argument at #{location.first}:#{location[1]}" unless lambda_node

          array_nodes = lambda_node.body.compact_child_nodes.first
          nodes = array_nodes.elements

          texts = nodes.map do |node|
            range = node.location.start_offset...node.location.end_offset
            source.byteslice(range)
          end

          context_name =
            "[#{[labels, texts].transpose.map {|label, text| "#{label} = #{text}" }.join(" | ")}]"

          context(context_name) do
            nodes.each.with_index do |node, index|
              let(labels[index]) do
                if node.type == :true_node
                  true
                elsif node.type == :false_node
                  false
                elsif node.type == :nil_node
                  nil
                elsif node.type == :symbol_node
                  node.value.to_sym
                elsif node.type == :string_node
                  node.unescaped
                elsif node.type == :array_node
                  range = node.opening_loc.start_offset...node.closing_loc.end_offset
                  eval(source.byteslice(range)) # rubocop:disable Security/Eval
                elsif node.respond_to?(:value)
                  node.value
                elsif node.respond_to?(:content)
                  node.content
                else
                  loc = node.location
                  eval(source.byteslice(loc.start_offset...loc.end_offset)) # rubocop:disable Security/Eval
                end
              end
            end

            module_exec(&block)

            after(:each) do |example|
              if example.exception
                location = arg.source_location
                example.exception.backtrace.push("failed paramz: #{location.first}:#{location.last}")
              end
            end
          end
        end
      end

      private

        def spec_file_content(path)
          @spec_file_content ||= {}
          @spec_file_content[path] ||= File.read(path)
        end

        # Locate the lambda node for a paramz argument by its source location.
        # Parsing the whole file (instead of a single line) allows lambdas
        # that span multiple lines, including comments inside the array.
        def find_lambda_node(node, location)
          if node.is_a?(Prism::LambdaNode) && node.location.start_line == location[1] &&
             (location.length < 3 || node.location.start_column == location[2])
            return node
          end

          return nil unless node.respond_to?(:compact_child_nodes)

          node.compact_child_nodes.each do |child|
            found = find_lambda_node(child, location)
            return found if found
          end
          nil
        end
    end
  end

  module Core
    class ExampleGroup
      extend ::RSpec::Paramz::ExampleGroupMethods
    end
  end
end
