Minimax-Then-Total Balanced Assignment Solver
A small Ruby command-line tool for fairly assigning people to scarce resources based on ranked preferences.
Example use case:

Four people each rank four kinds of fruit. Each person can receive exactly one fruit, and each fruit can be assigned to exactly one person. The script finds the fairest assignment according to a minimax-then-total objective and reports all tied optimal assignments.

This is useful when you want something fairer than simply maximizing total happiness, because it prioritizes avoiding bad outcomes for any one person.

What Problem Does This Solve?
This project solves a linear balanced assignment problem.
There are:

n people
n items or resources
One item assigned to each person
One person assigned to each item
A cost, rank, or dissatisfaction score for every possible person-item pairing

The goal is to find an assignment that is optimal according to a fairness-aware rule.
For example, if people rank fruits like this:
Person,Apple,Banana,Orange,Pear
Alice,1,2,3,4
Bob,2,1,4,3
Carol,1,3,2,4
Dave,4,2,1,3
Lower numbers mean better preferences:
1 = favorite
2 = second choice
3 = third choice
4 = least favorite

Optimization Rule
This solver uses a minimax-then-total objective.
It optimizes in two stages:

Minimize the worst individual assigned cost.
Among assignments with the same worst individual cost, minimize the total cost.

In other words, it compares assignments lexicographically by:
[worst_individual_cost, total_cost]
For example, this assignment:
2, 2, 3, 3

Worst individual cost: 3
Total cost: 10
beats this assignment:
1, 1, 1, 4

Worst individual cost: 4
Total cost: 7
because the first assignment avoids giving anyone their fourth choice.
This makes the result more fairness-oriented than a simple total-cost-minimizing assignment.

Tie Handling
Unlike a basic assignment solver that returns only one optimal answer, this script reports all tied optimal assignments.
This is useful if you want to run a follow-up poll among the tied optimal outcomes.
For example, if three different assignments all have:
Worst individual cost: 2
Total cost: 6
the script will print all three.
You can then present those tied assignments as options in a second poll.

How It Works
The script uses dynamic programming over item subsets.
Each subset is represented as a bitmask. For example:
0b0101
means items 0 and 2 have already been assigned.
For each bitmask, the solver tracks partial assignments for the first k people, where k is the number of assigned items in the mask.

Pareto Frontier
To correctly preserve possible ties, the script maintains a Pareto frontier of partial solutions for each mask.
Each partial solution stores:
[worst_individual_cost_so_far, total_cost_so_far]
A partial solution is discarded only if another partial solution dominates it.
A solution A dominates solution B if:
A.worst_individual_cost <= B.worst_individual_cost
A.total_cost <= B.total_cost
and A is strictly better in at least one of those two values.
This lets the solver avoid keeping obviously inferior partial assignments while still preserving alternatives that may later lead to tied optimal final assignments.

Requirements

Ruby
No external gems required

The script uses Ruby’s standard csv library.

Input Format
Input should be a CSV file.
The first column should contain person names. Each remaining column should represent an item or resource.
Example:
Person,Apple,Banana,Orange,Pear
Alice,1,2,3,4
Bob,2,1,4,3
Carol,1,3,2,4
Dave,4,2,1,3
The number of people must equal the number of items. This is a balanced assignment problem.
Scores may be integers or decimals.
Examples:
1
2
3.5
0.75
The script parses scores as Ruby Rational values to avoid floating-point comparison issues when determining ties.

Usage
Save the script as:
assign_minimax_ties.rb
Run:
ruby assign_minimax_ties.rb preferences.csv

Example Output
Optimal minimax-then-total tied assignments
===========================================

Worst individual cost: 2
Total cost: 6

Assignment #1
--------------------
Alice -> Apple  cost: 1
Bob -> Banana  cost: 1
Carol -> Orange  cost: 2
Dave -> Pear  cost: 2

Assignment #2
--------------------
Alice -> Banana  cost: 2
Bob -> Apple  cost: 2
Carol -> Orange  cost: 1
Dave -> Pear  cost: 1

Number of tied optimal assignments: 2

You can re-run the poll using these 2 assignments as the choices.

Recommended Polling Workflow

Create a ranked-preference poll.
Ask each person to rank every item or resource.
Export the results as CSV.
Convert ranks into the required input format.
Run this script.
If there is a unique optimal assignment, use it.
If there are tied optimal assignments, run a second poll using those tied assignments as the available options.


Example Use Cases
This tool can be used for assigning scarce or indivisible resources such as:

Fruit, snacks, or meal choices
Time slots
Presentation dates
Rooms
Project topics
Equipment
Seats
Office spaces
Lab resources
Task assignments

It works best when:

Each participant receives exactly one item.
Each item can be assigned to exactly one participant.
Participants can express ranked or scored preferences.


Limitations
This script currently assumes a balanced assignment problem:
number of people = number of items
If you have more people than items, or more items than people, you can adapt the problem by adding dummy rows or dummy columns.
For example:

If there are more items than people, add dummy people.
If there are more people than items, add dummy items representing “no assignment” or another fallback outcome.

Be thoughtful when using dummy entries, since their costs affect the fairness result.

Algorithmic Notes
This is not a naive brute-force enumeration of all complete assignments.
A brute-force method would check all:
n!
possible full assignments.
This solver instead uses dynamic programming over subsets, with Pareto frontiers to preserve non-dominated partial solutions and tie paths.
The state space is based on:
2^n
item masks, though each mask may contain multiple Pareto-optimal partial states.
For small and medium balanced assignment problems, this is usually practical.

Interpreting Rankings as Costs
The script minimizes costs.
If your poll uses rankings like:
1 = favorite
2 = second favorite
3 = third favorite
4 = least favorite
you can use those rankings directly.
You can also use zero-based dissatisfaction scores:
0 = favorite
1 = second favorite
2 = third favorite
3 = least favorite
Both approaches produce the same relative assignment choices if every person ranks the same number of items.

Fairness Philosophy
This tool is designed for situations where you care not only about total satisfaction, but also about preventing one person from getting a much worse outcome than everyone else.
A pure total-cost objective might choose:
1, 1, 1, 5
because the total is low.
The minimax-then-total objective may instead choose:
2, 2, 2, 2
because nobody receives a very bad outcome.
That tradeoff is intentional.

Attribution
This README and the accompanying Ruby script were developed with substantial assistance from U-M GPT, an AI assistant powered by GPT-5.5.
The AI contribution included:

Identifying the problem as a linear balanced assignment problem
Recommending a minimax-then-total fairness objective
Designing the dynamic programming approach
Adding Pareto frontier tracking to preserve tied optimal assignments
Writing the Ruby implementation
Explaining the algorithm and usage in this README

Human contribution included:

Defining the original use case
Specifying the desired fairness behavior
Requesting tie reporting for follow-up polling
Reviewing and adapting the final code for the intended repository
