RSpec.describe RSpec::Paramz do
  describe "#paramz with comments" do
    paramz(
      -> { [:a, :b, :answer] }, # labels
      -> {
        [
          1, # a
          2, # b
          3, # answer
        ]
      },
      -> { [3, 8, 11] }, # second case
    ) do
      it "do additions" do
        expect(a + b).to eq answer
      end
    end

    describe "hash inside string" do
      paramz(
        -> { [:a, :b, :answer] },
        -> { ["a#b", "b", "a#bb"] }, # '#' inside strings is not a comment
      ) do
        it "do concatenations" do
          expect(a + b).to eq answer
        end
      end
    end
  end
end
