import 'dotenv/config';
import { Prisma, PrismaClient, UserIdentityStatus } from '@prisma/client';

if (process.env.NODE_ENV !== 'development') {
  console.error('This command is available only when NODE_ENV=development.');
  process.exitCode = 1;
} else {
  const email = process.argv[2]?.trim().toLowerCase();
  if (
    !email ||
    email.length > 254 ||
    !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)
  ) {
    console.error('Usage: npm run dev:verify-user -- <existing-test-email>');
    process.exitCode = 1;
  } else {
    const prisma = new PrismaClient();
    try {
      const user = await prisma.user.update({
        where: { email },
        data: { identityStatus: UserIdentityStatus.VERIFIED },
        select: { email: true },
      });
      console.log(`Development test account verified: ${user.email}`);
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2025'
      ) {
        console.error('No existing account was found for that e-mail address.');
        process.exitCode = 1;
      } else {
        throw error;
      }
    } finally {
      await prisma.$disconnect();
    }
  }
}
