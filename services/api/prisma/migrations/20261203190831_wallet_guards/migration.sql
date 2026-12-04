-- Coins and earnings can never go below zero, even if application code has a bug.
ALTER TABLE "Wallet" ADD CONSTRAINT "wallet_coin_balance_non_negative" CHECK ("coinBalance" >= 0);
ALTER TABLE "Wallet" ADD CONSTRAINT "wallet_earnings_non_negative" CHECK ("earningsPaise" >= 0);
-- Ratings are 1-5 stars.
ALTER TABLE "CallRating" ADD CONSTRAINT "call_rating_stars_range" CHECK ("stars" BETWEEN 1 AND 5);
-- A user cannot block themselves.
ALTER TABLE "Block" ADD CONSTRAINT "block_not_self" CHECK ("blockerId" <> "blockedId");
