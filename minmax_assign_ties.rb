#!/usr/bin/env ruby

require "csv"

if ARGV.empty?
  puts "Usage: ruby assign_minimax_ties.rb preferences.csv"
  exit 1
end

filename = ARGV[0]

table = CSV.read(filename, headers: true)

people = table.map { |row| row[0] }
items = table.headers[1..]

costs = table.map do |row|
  items.map do |item|
    value = row[item]

    if value.nil? || value.strip.empty?
      raise "Missing value for #{row[0]} / #{item}"
    end

    # Use Rational so integer and decimal scores compare exactly.
    # Examples: "1" => 1/1, "1.5" => 3/2
    Rational(value.strip)
  end
end

n_people = people.length
n_items = items.length

unless n_people == n_items
  raise "This script expects a balanced assignment problem: same number of people and items."
end

n = n_people
full_mask = (1 << n) - 1

State = Struct.new(:max_cost, :total_cost, :parents)
Parent = Struct.new(:prev_state, :person_index, :item_index)

def popcount(x)
  count = 0

  while x > 0
    count += x & 1
    x >>= 1
  end

  count
end

def format_num(x)
  if x.is_a?(Rational)
    if x.denominator == 1
      x.numerator.to_s
    else
      "#{x.to_f} (#{x})"
    end
  else
    x.to_s
  end
end

# Does objective A dominate objective B?
#
# Objective is:
#   [worst_individual_cost_so_far, total_cost_so_far]
#
# A dominates B if A is no worse on both dimensions and strictly better
# on at least one.
def dominates?(a_max, a_total, b_max, b_total)
  a_max <= b_max &&
    a_total <= b_total &&
    (a_max < b_max || a_total < b_total)
end

# Add a state to a Pareto frontier.
#
# If an equivalent state already exists, merge its parent pointer.
# If the new state is dominated, discard it.
# If it dominates existing states, remove them.
def add_state(frontier, max_cost, total_cost, parent)
  existing = frontier.find do |state|
    state.max_cost == max_cost && state.total_cost == total_cost
  end

  if existing
    existing.parents << parent
    return existing
  end

  dominated = frontier.any? do |state|
    dominates?(state.max_cost, state.total_cost, max_cost, total_cost)
  end

  return nil if dominated

  frontier.reject! do |state|
    dominates?(max_cost, total_cost, state.max_cost, state.total_cost)
  end

  new_state = State.new(max_cost, total_cost, [parent])
  frontier << new_state
  new_state
end

# dp[mask] is a Pareto frontier of states.
#
# mask represents which items have already been assigned.
#
# Example:
#   mask = 0b0101 means items 0 and 2 have been assigned.
#
# Each state stores:
#   max_cost   = worst individual cost so far
#   total_cost = total cost so far
#   parents    = ways to reach this state
dp = Array.new(1 << n) { [] }

# Initial state:
# no one assigned yet, total cost zero, no max cost yet.
initial_state = State.new(nil, Rational(0), [])
dp[0] << initial_state

(0..full_mask).each do |mask|
  person_index = popcount(mask)
  next if person_index >= n

  dp[mask].each do |state|
    n.times do |item_index|
      item_already_used = (mask & (1 << item_index)) != 0
      next if item_already_used

      assignment_cost = costs[person_index][item_index]

      new_max =
        if state.max_cost.nil?
          assignment_cost
        else
          [state.max_cost, assignment_cost].max
        end

      new_total = state.total_cost + assignment_cost
      new_mask = mask | (1 << item_index)

      parent = Parent.new(state, person_index, item_index)

      add_state(dp[new_mask], new_max, new_total, parent)
    end
  end
end

final_states = dp[full_mask]

if final_states.empty?
  raise "No assignment found."
end

# Minimax-then-total:
# 1. Minimize the worst individual cost.
# 2. Among those, minimize total cost.
best_state = final_states.min_by do |state|
  [state.max_cost, state.total_cost]
end

best_max = best_state.max_cost
best_total = best_state.total_cost

optimal_states = final_states.select do |state|
  state.max_cost == best_max && state.total_cost == best_total
end

# Recursively enumerate all assignment paths leading to an optimal state.
def each_assignment_from_state(state, chosen_pairs = [], &block)
  if state.parents.empty?
    yield chosen_pairs.reverse
  else
    state.parents.each do |parent|
      new_chosen_pairs = chosen_pairs + [[parent.person_index, parent.item_index]]
      each_assignment_from_state(parent.prev_state, new_chosen_pairs, &block)
    end
  end
end

puts
puts "Optimal minimax-then-total tied assignments"
puts "==========================================="
puts
puts "Worst individual cost: #{format_num(best_max)}"
puts "Total cost: #{format_num(best_total)}"
puts

assignment_count = 0

optimal_states.each do |state|
  each_assignment_from_state(state) do |assignment|
    assignment_count += 1

    puts "Assignment ##{assignment_count}"
    puts "-" * 20

    assignment.each do |person_index, item_index|
      person = people[person_index]
      item = items[item_index]
      cost = costs[person_index][item_index]

      puts "#{person} -> #{item}  cost: #{format_num(cost)}"
    end

    puts
  end
end

puts "Number of tied optimal assignments: #{assignment_count}"
puts

if assignment_count > 1
  puts "You can re-run the poll using these #{assignment_count} assignments as the choices."
else
  puts "There was a unique optimal assignment."
end
