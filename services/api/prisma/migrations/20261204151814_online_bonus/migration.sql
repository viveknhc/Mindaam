-- AlterTable
ALTER TABLE "OnlineSession" ADD COLUMN     "bonusPaise" INTEGER,
ADD COLUMN     "settledAt" TIMESTAMP(3);

-- CreateIndex
CREATE INDEX "OnlineSession_offlineAt_settledAt_idx" ON "OnlineSession"("offlineAt", "settledAt");
