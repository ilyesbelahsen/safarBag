import { PrismaClient, UserRole } from '@prisma/client';

function readArguments(args) {
  const values = new Map();
  for (let index = 0; index < args.length; index += 2) {
    const key = args[index];
    const value = args[index + 1];
    if (!['--email', '--actor'].includes(key) || !value || values.has(key)) {
      throw new Error(
        'Usage: npm run admin:grant -- --email admin@example.com --actor "operator or ticket"',
      );
    }
    values.set(key, value);
  }
  const email = values.get('--email')?.trim().toLowerCase();
  const actor = values.get('--actor')?.trim();
  if (!email || !actor || actor.length > 254) {
    throw new Error(
      'Both --email and --actor are required; actor must be at most 254 characters.',
    );
  }
  return { email, actor };
}

const { email, actor } = readArguments(process.argv.slice(2));
const prisma = new PrismaClient();

try {
  const result = await prisma.$transaction(async (transaction) => {
    const user = await transaction.user.findFirst({
      where: { email, deletedAt: null },
      select: {
        id: true,
        role: true,
        emailVerifiedAt: true,
        passwordHash: true,
        suspendedAt: true,
      },
    });
    if (!user) {
      throw new Error('No active account exists for that e-mail address.');
    }
    if (!user.emailVerifiedAt || !user.passwordHash || user.suspendedAt) {
      throw new Error(
        'The account must have a verified e-mail, a password, and no suspension.',
      );
    }
    if (user.role === UserRole.ADMIN) {
      throw new Error('This account is already an administrator.');
    }

    const promoted = await transaction.user.updateMany({
      where: { id: user.id, role: UserRole.USER, deletedAt: null },
      data: { role: UserRole.ADMIN },
    });
    if (promoted.count !== 1) {
      throw new Error('The account role changed while it was being promoted.');
    }
    await transaction.adminAuditLog.create({
      data: {
        actorLabel: actor,
        action: 'ADMIN_ROLE_GRANTED',
        targetType: 'USER',
        targetId: user.id,
      },
    });
    return user.id;
  });
  console.log(`Administrator role granted to account ${result}.`);
} catch (error) {
  console.error(error instanceof Error ? error.message : 'Administrator grant failed.');
  process.exitCode = 1;
} finally {
  await prisma.$disconnect();
}
